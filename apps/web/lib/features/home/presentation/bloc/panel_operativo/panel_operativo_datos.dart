import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Indicadores de la fila de KPI del panel operativo
class PanelKpis extends Equatable {
  const PanelKpis({
    required this.serviciosHoy,
    required this.serviciosAyer,
    required this.programados,
    required this.urgentes,
    required this.enRuta,
    required this.enDestino,
    required this.flotaDisponible,
    required this.flotaTotal,
    required this.flotaTaller,
    required this.flotaBaja,
    required this.incidenciasAlta,
    required this.incidenciasMedia,
    required this.incidenciasBaja,
  });

  final int serviciosHoy;
  final int serviciosAyer;
  final int programados;
  final int urgentes;

  /// Traslados con el conductor operando (sin contar los que ya están en destino)
  final int enRuta;
  final int enDestino;

  final int flotaDisponible;
  final int flotaTotal;

  /// Mantenimiento o reparación
  final int flotaTaller;
  final int flotaBaja;

  /// Crítica + alta
  final int incidenciasAlta;
  final int incidenciasMedia;
  final int incidenciasBaja;

  int get enCurso => enRuta + enDestino;
  int get incidenciasAbiertas => incidenciasAlta + incidenciasMedia + incidenciasBaja;

  /// Variación porcentual frente a ayer (null si ayer no hubo servicios)
  int? get variacionVsAyer =>
      serviciosAyer == 0 ? null : (((serviciosHoy - serviciosAyer) / serviciosAyer) * 100).round();

  /// Porcentaje de flota libre (entero, sin decimales)
  int get porcentajeFlotaLibre => flotaTotal == 0 ? 0 : ((flotaDisponible / flotaTotal) * 100).round();

  @override
  List<Object?> get props => <Object?>[
        serviciosHoy,
        serviciosAyer,
        programados,
        urgentes,
        enRuta,
        enDestino,
        flotaDisponible,
        flotaTotal,
        flotaTaller,
        flotaBaja,
        incidenciasAlta,
        incidenciasMedia,
        incidenciasBaja,
      ];
}

/// Servicios de un tramo de 2 horas del gráfico (hora = inicio del tramo)
class ServiciosTramo extends Equatable {
  const ServiciosTramo({required this.hora, required this.programados, required this.urgentes});

  final int hora;
  final int programados;
  final int urgentes;

  int get total => programados + urgentes;

  @override
  List<Object?> get props => <Object?>[hora, programados, urgentes];
}

/// Estado operativo de un vehículo en el panel
enum EstadoVehiculoPanel {
  enServicio('En servicio'),
  disponible('Disponible'),
  taller('Taller'),
  fueraServicio('Fuera de servicio');

  const EstadoVehiculoPanel(this.label);

  final String label;
}

/// Fila de la tarjeta "Estado de la flota"
class VehiculoPanel extends Equatable {
  const VehiculoPanel({
    required this.matricula,
    required this.clasificacion,
    required this.tripulacion,
    required this.estado,
  });

  final String matricula;
  final String clasificacion;

  /// Nombres del personal en turno ahora con ese vehículo (vacío = sin dotación)
  final List<String> tripulacion;
  final EstadoVehiculoPanel estado;

  @override
  List<Object?> get props => <Object?>[matricula, clasificacion, tripulacion, estado];
}

/// Cobertura del cuadrante de hoy en una franja
class CoberturaFranja extends Equatable {
  const CoberturaFranja({required this.franja, required this.programado, required this.requerido});

  final TipoTurno franja;
  final int programado;
  final int requerido;

  /// Porcentaje entero (100 si no se requiere nadie)
  int get porcentaje => requerido == 0 ? 100 : ((programado / requerido) * 100).round();

  @override
  List<Object?> get props => <Object?>[franja, programado, requerido];
}

/// Datos ya calculados del panel de control operativo
class PanelOperativoDatos extends Equatable {
  const PanelOperativoDatos({
    required this.kpis,
    required this.tramos,
    required this.proximos,
    required this.flota,
    required this.cobertura,
    required this.calculadoA,
  });

  final PanelKpis kpis;
  final List<ServiciosTramo> tramos;

  /// Traslados sin cerrar programados en la próxima hora
  final List<TrasladoEntity> proximos;
  final List<VehiculoPanel> flota;

  /// Vacío si no hay dotaciones configuradas
  final List<CoberturaFranja> cobertura;

  /// Momento de referencia del cálculo (resalta el tramo actual)
  final DateTime calculadoA;

  @override
  List<Object?> get props => <Object?>[kpis, tramos, proximos, flota, cobertura, calculadoA];
}
