import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_modelos.dart';
import 'package:equatable/equatable.dart';

/// Estado del asistente "Mover desde vehículo" (a otro vehículo o al almacén)
class MoverVehiculoState extends Equatable {
  const MoverVehiculoState({
    this.cargando = false,
    this.error,
    this.vehiculos = const <VehiculoEntity>[],
    this.almacenes = const <AlmacenEntity>[],
    this.lotes = const <LoteMovible>[],
    this.ejecutando = false,
    this.progreso = 0,
    this.resultados,
  });

  final bool cargando;
  final String? error;

  /// Vehículos activos (origen y destinos posibles)
  final List<VehiculoEntity> vehiculos;

  /// Almacenes físicos a los que se puede devolver
  final List<AlmacenEntity> almacenes;

  /// Lotes del vehículo de origen
  final List<LoteMovible> lotes;

  final bool ejecutando;

  /// Lotes ya procesados durante [ejecutando]
  final int progreso;

  /// Resultado final (null hasta que termina la ejecución)
  final List<MovimientoLoteResultado>? resultados;

  bool get terminado => resultados != null;

  List<LoteMovible> get seleccionados =>
      lotes.where((LoteMovible l) => l.incluido && l.cantidad > 0).toList();

  MoverVehiculoState copyWith({
    bool? cargando,
    String? error,
    bool limpiarError = false,
    List<VehiculoEntity>? vehiculos,
    List<AlmacenEntity>? almacenes,
    List<LoteMovible>? lotes,
    bool? ejecutando,
    int? progreso,
    List<MovimientoLoteResultado>? resultados,
  }) {
    return MoverVehiculoState(
      cargando: cargando ?? this.cargando,
      error: limpiarError ? null : (error ?? this.error),
      vehiculos: vehiculos ?? this.vehiculos,
      almacenes: almacenes ?? this.almacenes,
      lotes: lotes ?? this.lotes,
      ejecutando: ejecutando ?? this.ejecutando,
      progreso: progreso ?? this.progreso,
      resultados: resultados ?? this.resultados,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[cargando, error, vehiculos, almacenes, lotes, ejecutando, progreso, resultados];
}
