import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Situación de la carga del estado de la flota
enum ItsFlotaCarga { inicial, cargando, cargado, error }

/// Estado de la pantalla ITS: situación de la ITS de cada vehículo
class ItsFlotaState extends Equatable {
  const ItsFlotaState({
    this.carga = ItsFlotaCarga.inicial,
    this.flota = const <ItsEstadoVehiculoEntity>[],
    this.error,
  });

  final ItsFlotaCarga carga;
  final List<ItsEstadoVehiculoEntity> flota;
  final String? error;

  /// Ya se ha cargado alguna vez (para no parpadear en las recargas)
  bool get tieneDatos => carga == ItsFlotaCarga.cargado || flota.isNotEmpty;

  ItsFlotaState copyWith({ItsFlotaCarga? carga, List<ItsEstadoVehiculoEntity>? flota, String? error}) {
    return ItsFlotaState(carga: carga ?? this.carga, flota: flota ?? this.flota, error: error);
  }

  @override
  List<Object?> get props => <Object?>[carga, flota, error];
}
