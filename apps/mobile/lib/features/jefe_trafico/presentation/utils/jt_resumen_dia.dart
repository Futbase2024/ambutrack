import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

import 'jt_formato.dart';

/// Indicadores del día para el Inicio del modo Tráfico
class JtResumenDia extends Equatable {
  const JtResumenDia({
    required this.conteos,
    required this.sinAsignar,
    required this.proximos,
    required this.incidencias,
    required this.vehiculosEnServicio,
    required this.vehiculosConGps,
    required this.etiquetas,
  });

  /// Traslados de hoy por grupo de estado
  final Map<GrupoTraslado, int> conteos;

  /// Traslados por iniciar sin conductor o sin vehículo
  final int sinAsignar;

  /// Próximos traslados por iniciar (por hora), máx. 5
  final List<TrasladoEntity> proximos;

  /// Incidencias de servicio sin resolver (las más antiguas primero)
  final List<IncidenciaTrasladoEntity> incidencias;

  /// Vehículos distintos con algún traslado en curso
  final int vehiculosEnServicio;

  /// Vehículos que han enviado posición en los últimos 15 minutos
  final int vehiculosConGps;

  /// Etiqueta de vehículo por ID
  final Map<String, String> etiquetas;

  int total() => conteos.values.fold<int>(0, (int a, int b) => a + b);

  static const Duration gpsReciente = Duration(minutes: 15);

  factory JtResumenDia.calcular({
    required List<TrasladoEntity> traslados,
    required List<IncidenciaTrasladoEntity> incidencias,
    required List<UbicacionVehiculoEntity> ubicaciones,
    required Map<String, String> etiquetas,
    DateTime? ahora,
  }) {
    final DateTime now = ahora ?? DateTime.now();
    final List<TrasladoEntity> porIniciar = traslados.where(GrupoTraslado.pendientes.contiene).toList()
      ..sort(compararPorHora);
    return JtResumenDia(
      conteos: <GrupoTraslado, int>{
        for (final GrupoTraslado g in GrupoTraslado.values) g: traslados.where(g.contiene).length,
      },
      sinAsignar: porIniciar.where((TrasladoEntity t) => t.idPersonalConductor == null || t.idVehiculo == null).length,
      proximos: porIniciar.take(5).toList(),
      incidencias: incidencias,
      vehiculosEnServicio: traslados
          .where(GrupoTraslado.enCurso.contiene)
          .map((TrasladoEntity t) => t.idVehiculo)
          .whereType<String>()
          .toSet()
          .length,
      vehiculosConGps: ubicaciones
          .where((UbicacionVehiculoEntity u) => now.difference(u.timestamp.toLocal()) <= gpsReciente)
          .length,
      etiquetas: etiquetas,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    conteos,
    sinAsignar,
    proximos,
    incidencias,
    vehiculosEnServicio,
    vehiculosConGps,
    etiquetas,
  ];
}

/// Orden por hora programada (sin hora al final)
int compararPorHora(TrasladoEntity a, TrasladoEntity b) {
  final DateTime? ha = a.horaProgramada;
  final DateTime? hb = b.horaProgramada;
  if (ha == null || hb == null) {
    return ha == null ? (hb == null ? 0 : 1) : -1;
  }
  return (ha.hour * 60 + ha.minute).compareTo(hb.hour * 60 + hb.minute);
}
