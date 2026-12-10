import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Resultado de la última operación lanzada desde el historial
enum ItsHistorialOperacion { ninguna, eliminando, eliminada, error }

/// Historial de ITS de un vehículo y su estado actual
class ItsHistorialState extends Equatable {
  const ItsHistorialState({
    this.cargando = true,
    this.items = const <VehiculoItsEntity>[],
    this.estado,
    this.error,
    this.operacion = ItsHistorialOperacion.ninguna,
    this.errorOperacion,
  });

  final bool cargando;
  final List<VehiculoItsEntity> items;
  final ItsEstadoVehiculoEntity? estado;
  final String? error;
  final ItsHistorialOperacion operacion;
  final String? errorOperacion;

  ItsHistorialState copyWith({
    bool? cargando,
    List<VehiculoItsEntity>? items,
    ItsEstadoVehiculoEntity? estado,
    String? error,
    ItsHistorialOperacion operacion = ItsHistorialOperacion.ninguna,
    String? errorOperacion,
  }) {
    return ItsHistorialState(
      cargando: cargando ?? this.cargando,
      items: items ?? this.items,
      estado: estado ?? this.estado,
      error: error,
      operacion: operacion,
      errorOperacion: errorOperacion,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, items, estado, error, operacion, errorOperacion];
}
