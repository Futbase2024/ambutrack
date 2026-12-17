import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/administracion/multicentro/domain/repositories/empresas_tenant_repository.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/optimizador_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/resolutor_puntos_ruta.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_dialog.dart';
import 'package:flutter/material.dart';

/// Asigna los traslados [ids] al conductor y vehículo de [recurso]
typedef AsignarRuta = void Function(List<String> ids, RecursoTurno recurso);

/// Abre la ventana de ruta compartida (desde la jornada de un conductor o desde el mapa)
class RutaCompartidaApertura {
  const RutaCompartidaApertura._();

  static const Duration _gpsVigente = Duration(hours: 3);

  /// Ruta de un conductor desde su jornada: vehículo fijo, sale de su GPS si es reciente
  static Future<void> abrir(
    BuildContext context, {
    required RecursoTurno recurso,
    required List<TrasladoEntity> traslados,
    required DateTime dia,
    required UbicacionVehiculoEntity? ultimaUbicacion,
    required String Function(TrasladoEntity t) nombre,
    required LugarTexto lugar,
  }) {
    // Una posición de hace horas (vehículo apagado, ayer…) no sirve como salida
    final UbicacionVehiculoEntity? u = ultimaUbicacion;
    final UbicacionVehiculoEntity? gps =
        u != null && DateTime.now().difference(u.timestamp) < _gpsVigente ? u : null;
    final Future<CalculoRutaCompartida> calculo = _crearCalculo(lugar);
    return RutaCompartidaDialog.show(
      context,
      RutaCompartidaDialog(
        titulo: recurso.nombreConductor,
        traslados: traslados,
        recurso: recurso,
        calcular: (List<TrasladoEntity> ts, RecursoTurno? r) async => (await calculo).calcular(
          traslados: ts,
          nombre: nombre,
          dia: dia,
          capacidad: _capacidad(r),
          posicion: gps == null ? null : PuntoRuta(latitud: gps.latitud, longitud: gps.longitud, nombre: 'Vehículo'),
        ),
        reordenar: (PropuestaRutaCompartida p, List<ParadaRuta> orden) async => (await calculo).reordenar(p, orden),
        guardar: (PropuestaRutaCompartida p, RecursoTurno? _) => _guardar(p, traslados),
      ),
    );
  }

  /// Ruta hecha a mano desde el mapa con los traslados elegidos por coordinación.
  ///
  /// Se puede elegir el vehículo (plazas para el cálculo; al aplicar, se le asignan
  /// los traslados si hay [onAsignar]). Sale de la primera recogida.
  static Future<void> abrirSeleccion(
    BuildContext context, {
    required List<TrasladoEntity> traslados,
    required List<RecursoTurno> recursos,
    required DateTime dia,
    required String Function(TrasladoEntity t) nombre,
    required LugarTexto lugar,
    AsignarRuta? onAsignar,
  }) {
    final Future<CalculoRutaCompartida> calculo = _crearCalculo(lugar);
    final Set<String?> conductores = traslados.map((TrasladoEntity t) => t.idConductor).toSet();
    final RecursoTurno? comun = conductores.length == 1 && conductores.first != null
        ? recursos.where((RecursoTurno r) => r.idConductor == conductores.first).firstOrNull
        : null;
    final int n = traslados.length;
    return RutaCompartidaDialog.show(
      context,
      RutaCompartidaDialog(
        titulo: '$n traslado${n == 1 ? '' : 's'} elegido${n == 1 ? '' : 's'}',
        traslados: traslados,
        recurso: comun,
        recursos: recursos,
        asignaAlAplicar: onAsignar != null,
        calcular: (List<TrasladoEntity> ts, RecursoTurno? r) async => (await calculo).calcular(
          traslados: ts,
          nombre: nombre,
          dia: dia,
          capacidad: _capacidad(r),
        ),
        reordenar: (PropuestaRutaCompartida p, List<ParadaRuta> orden) async => (await calculo).reordenar(p, orden),
        guardar: (PropuestaRutaCompartida p, RecursoTurno? r) async {
          await _guardar(p, traslados);
          final AsignarRuta? asignar = onAsignar;
          if (r != null && asignar != null) {
            final List<String> ids = <String>[
              for (final TrasladoEntity t in p.traslados.values)
                if (t.idConductor != r.idConductor || t.idVehiculo != r.idVehiculo) t.id,
            ];
            if (ids.isNotEmpty) {
              asignar(ids, r);
            }
          }
        },
      ),
    );
  }

  static CapacidadVehiculo _capacidad(RecursoTurno? r) => r == null
      ? CapacidadVehiculo.porDefecto
      : CapacidadVehiculo.desde(camillas: r.capacidadCamilla, asientos: r.capacidadPasajeros);

  /// Cálculo con los parámetros de la empresa (si no se pueden leer, los de por defecto)
  static Future<CalculoRutaCompartida> _crearCalculo(LugarTexto lugar) async {
    ParametrosEmpresaEntity p = const ParametrosEmpresaEntity();
    try {
      p = await getIt<EmpresasTenantRepository>().getParametros();
    } catch (e) {
      debugPrint('🧭 Ruta: parámetros de empresa no disponibles, se usan los de por defecto: $e');
    }
    return CalculoRutaCompartida(
      resolutor: ResolutorPuntosRuta(lugar: lugar),
      optimizador: OptimizadorRutaCompartida(
        paradaSegundos: p.rutaParadaMin * 60.0,
        paradaCamillaSegundos: p.rutaParadaCamillaMin * 60.0,
        margenRetrasoSegundos: p.rutaMargenRetrasoMin * 60.0,
        adelantoMaxSegundos: p.rutaAdelantoMin * 60.0,
      ),
    );
  }

  static Future<void> _guardar(PropuestaRutaCompartida p, List<TrasladoEntity> traslados) {
    final RutasCompartidasDataSource rutas = RutasCompartidasDataSourceFactory.createSupabase();
    return rutas.guardar(
      p.orden,
      // Los que se quedan fuera (quitados, sin ubicar o ya en curso) pierden el orden anterior
      quitar: <String>[
        for (final TrasladoEntity t in traslados)
          if (!p.traslados.containsKey(t.id)) t.id,
      ],
    );
  }
}
