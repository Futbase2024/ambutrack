import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';
import 'package:equatable/equatable.dart';

/// Estado de los asistentes de transferencia almacén → vehículo
class TransferenciaVehiculoState extends Equatable {
  const TransferenciaVehiculoState({
    this.cargando = false,
    this.error,
    this.vehiculos = const <VehiculoEntity>[],
    this.destinos = const <DestinoVehiculo>[],
    this.lineas = const <LineaReposicion>[],
    this.ejecutando = false,
    this.progreso = 0,
    this.resultados,
  });

  final bool cargando;
  final String? error;

  /// Vehículos activos (destinos posibles)
  final List<VehiculoEntity> vehiculos;

  /// Situación de cada vehículo respecto al producto a transferir
  final List<DestinoVehiculo> destinos;

  /// Líneas del vehículo a reponer (modo reposición completa)
  final List<LineaReposicion> lineas;

  final bool ejecutando;

  /// Transferencias ya ejecutadas durante [ejecutando]
  final int progreso;

  /// Resultado final (null hasta que termina la ejecución)
  final List<TransferenciaResultado>? resultados;

  bool get terminado => resultados != null;

  TransferenciaVehiculoState copyWith({
    bool? cargando,
    String? error,
    bool limpiarError = false,
    List<VehiculoEntity>? vehiculos,
    List<DestinoVehiculo>? destinos,
    List<LineaReposicion>? lineas,
    bool? ejecutando,
    int? progreso,
    List<TransferenciaResultado>? resultados,
  }) {
    return TransferenciaVehiculoState(
      cargando: cargando ?? this.cargando,
      error: limpiarError ? null : (error ?? this.error),
      vehiculos: vehiculos ?? this.vehiculos,
      destinos: destinos ?? this.destinos,
      lineas: lineas ?? this.lineas,
      ejecutando: ejecutando ?? this.ejecutando,
      progreso: progreso ?? this.progreso,
      resultados: resultados ?? this.resultados,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[cargando, error, vehiculos, destinos, lineas, ejecutando, progreso, resultados];
}
