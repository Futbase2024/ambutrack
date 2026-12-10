import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_calculator.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_datos.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/widgets/common/traslado_gestion_helpers.dart';

/// Datos en bruto que se leen de Supabase para el panel operativo
class PanelOperativoFuentes {
  const PanelOperativoFuentes({
    required this.trasladosHoy,
    required this.trasladosAyer,
    required this.vehiculos,
    required this.turnosHoy,
    required this.dotaciones,
    required this.plantillas,
    required this.festivos,
    required this.incidencias,
  });

  final List<TrasladoEntity> trasladosHoy;
  final List<TrasladoEntity> trasladosAyer;
  final List<VehiculoEntity> vehiculos;
  final List<TurnoEntity> turnosHoy;
  final List<DotacionEntity> dotaciones;
  final List<PlantillaTurnoEntity> plantillas;
  final List<ExcepcionFestivoEntity> festivos;
  final List<IncidenciaEntity> incidencias;
}

/// Cálculo puro del panel de control operativo (sin acceso a datos)
abstract final class PanelOperativoCalculator {
  /// Primer tramo del gráfico (06:00) y último (22:00), en tramos de 2 h
  static const int horaInicio = 6;
  static const int horaFin = 22;

  /// Estados que no cuentan como servicio del día
  static const Set<String> _descartados = <String>{'cancelado', 'anulado'};

  static PanelOperativoDatos calcular(PanelOperativoFuentes f, DateTime ahora) {
    final List<TrasladoEntity> hoy = f.trasladosHoy.where(_cuenta).toList();
    final Set<String> vehiculosEnServicio = hoy
        .where((TrasladoEntity t) => TrasladoGestion.estadosEnRuta.contains(t.estado) && t.idVehiculo != null)
        .map((TrasladoEntity t) => t.idVehiculo!)
        .toSet();
    final List<VehiculoPanel> flota = _flota(f.vehiculos, f.turnosHoy, vehiculosEnServicio, ahora);
    return PanelOperativoDatos(
      kpis: _kpis(f, hoy, flota),
      tramos: _tramos(hoy),
      proximos: _proximos(hoy, ahora),
      flota: flota,
      cobertura: _cobertura(f, ahora),
      calculadoA: ahora,
    );
  }

  static bool _cuenta(TrasladoEntity t) => !_descartados.contains(t.estado);

  /// Minuto del día de la hora programada (misma conversión que las rejillas de traslados)
  static int? minutoDelDia(TrasladoEntity t) {
    final DateTime? h = t.horaProgramada?.toLocal();
    return h == null ? null : h.hour * 60 + h.minute;
  }

  static PanelKpis _kpis(PanelOperativoFuentes f, List<TrasladoEntity> hoy, List<VehiculoPanel> flota) {
    final int urgentes = hoy.where(TrasladoGestion.esUrgente).length;
    final List<IncidenciaEntity> abiertas = f.incidencias
        .where((IncidenciaEntity i) => i.estado.name == 'reportada' || i.estado.name == 'enProceso')
        .toList();
    // Por nombre: el paquete exporta dos enums PrioridadIncidencia distintos
    int prioridad(Set<String> p) => abiertas.where((IncidenciaEntity i) => p.contains(i.prioridad.name)).length;
    int estado(EstadoVehiculoPanel e) => flota.where((VehiculoPanel v) => v.estado == e).length;
    return PanelKpis(
      serviciosHoy: hoy.length,
      serviciosAyer: f.trasladosAyer.where(_cuenta).length,
      programados: hoy.length - urgentes,
      urgentes: urgentes,
      enRuta: hoy
          .where((TrasladoEntity t) => TrasladoGestion.estadosEnRuta.contains(t.estado) && t.estado != 'en_destino')
          .length,
      enDestino: hoy.where((TrasladoEntity t) => t.estado == 'en_destino').length,
      flotaDisponible: estado(EstadoVehiculoPanel.disponible),
      flotaTotal: flota.length,
      flotaTaller: estado(EstadoVehiculoPanel.taller),
      flotaBaja: estado(EstadoVehiculoPanel.fueraServicio),
      incidenciasAlta: prioridad(<String>{'critica', 'alta'}),
      incidenciasMedia: prioridad(<String>{'media'}),
      incidenciasBaja: prioridad(<String>{'baja'}),
    );
  }

  /// Tramos de 2 h desde las 06:00; el último (22:00) incluye hasta las 23:59
  static List<ServiciosTramo> _tramos(List<TrasladoEntity> hoy) {
    const int n = (horaFin - horaInicio) ~/ 2 + 1;
    final List<int> prog = List<int>.filled(n, 0);
    final List<int> urg = List<int>.filled(n, 0);
    for (final TrasladoEntity t in hoy) {
      final int? m = minutoDelDia(t);
      if (m == null || m < horaInicio * 60) {
        continue;
      }
      final int i = ((m ~/ 60 - horaInicio) ~/ 2).clamp(0, n - 1);
      TrasladoGestion.esUrgente(t) ? urg[i]++ : prog[i]++;
    }
    return <ServiciosTramo>[
      for (int i = 0; i < n; i++) ServiciosTramo(hora: horaInicio + i * 2, programados: prog[i], urgentes: urg[i]),
    ];
  }

  /// Traslados sin cerrar con salida en la próxima hora
  static List<TrasladoEntity> _proximos(List<TrasladoEntity> hoy, DateTime ahora) {
    final int desde = ahora.hour * 60 + ahora.minute;
    final List<TrasladoEntity> lista = hoy.where((TrasladoEntity t) {
      final int? m = minutoDelDia(t);
      return m != null && m >= desde && m <= desde + 60 && !TrasladoGestion.estadosFinales.contains(t.estado);
    }).toList()
      ..sort((TrasladoEntity a, TrasladoEntity b) => minutoDelDia(a)!.compareTo(minutoDelDia(b)!));
    return lista;
  }

  static List<VehiculoPanel> _flota(
    List<VehiculoEntity> vehiculos,
    List<TurnoEntity> turnos,
    Set<String> enServicio,
    DateTime ahora,
  ) {
    List<String> tripulacion(String idVehiculo) => turnos
        .where((TurnoEntity t) =>
            t.activo && t.idVehiculo == idVehiculo && !ahora.isBefore(t.inicioReal) && ahora.isBefore(t.finReal))
        .map((TurnoEntity t) => t.nombrePersonal.toUpperCase())
        .toList();
    EstadoVehiculoPanel estado(VehiculoEntity v) {
      switch (v.estado) {
        case VehiculoEstado.baja:
          return EstadoVehiculoPanel.fueraServicio;
        case VehiculoEstado.mantenimiento:
        case VehiculoEstado.reparacion:
          return EstadoVehiculoPanel.taller;
        case VehiculoEstado.activo:
          return enServicio.contains(v.id) ? EstadoVehiculoPanel.enServicio : EstadoVehiculoPanel.disponible;
      }
    }

    final List<VehiculoPanel> lista = <VehiculoPanel>[
      for (final VehiculoEntity v in vehiculos)
        VehiculoPanel(
          matricula: v.matricula,
          clasificacion: (v.clasificacion?.trim().isNotEmpty ?? false) ? v.clasificacion!.trim() : v.tipoVehiculo,
          tripulacion: tripulacion(v.id),
          estado: estado(v),
        ),
    ]..sort((VehiculoPanel a, VehiculoPanel b) {
        final int e = a.estado.index.compareTo(b.estado.index);
        return e != 0 ? e : a.matricula.compareTo(b.matricula);
      });
    return lista;
  }

  static List<CoberturaFranja> _cobertura(PanelOperativoFuentes f, DateTime ahora) {
    if (f.dotaciones.isEmpty) {
      return const <CoberturaFranja>[];
    }
    final DateTime hoy = CoberturaCalculator.soloFecha(ahora);
    final CoberturaDia? dia = CoberturaCalculator.calcular(
      CoberturaInput(
        desde: hoy,
        hasta: hoy,
        turnos: f.turnosHoy,
        dotaciones: f.dotaciones,
        plantillas: f.plantillas,
        festivos: f.festivos,
      ),
    ).dia(hoy);
    if (dia == null) {
      return const <CoberturaFranja>[];
    }
    return <CoberturaFranja>[
      for (final TipoTurno franja in kFranjasPrincipales)
        CoberturaFranja(
          franja: franja,
          programado: dia.franja(franja).programado,
          requerido: dia.franja(franja).requerido,
        ),
    ];
  }
}
