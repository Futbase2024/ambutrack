import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/vehiculos/its/domain/repositories/its_repository.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_flota_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_historial_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Historial de ITS de un vehículo: carga, borrado (solo admin) y certificados
class ItsHistorialCubit extends Cubit<ItsHistorialState> {
  ItsHistorialCubit(this._repository, this.vehiculoId) : super(const ItsHistorialState());

  final ItsRepository _repository;
  final String vehiculoId;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
        _repository.getByVehiculo(vehiculoId),
        _repository.getEstadoVehiculo(vehiculoId),
      ]);
      emit(
        ItsHistorialState(
          cargando: false,
          items: r[0]! as List<VehiculoItsEntity>,
          estado: r[1] as ItsEstadoVehiculoEntity?,
        ),
      );
    } catch (e) {
      emit(state.copyWith(cargando: false, error: itsMensajeError(e)));
    }
  }

  Future<void> eliminar(String id) async {
    emit(state.copyWith(operacion: ItsHistorialOperacion.eliminando));
    try {
      await _repository.delete(id);
      emit(state.copyWith(operacion: ItsHistorialOperacion.eliminada));
      await cargar();
    } catch (e) {
      emit(state.copyWith(operacion: ItsHistorialOperacion.error, errorOperacion: itsMensajeError(e)));
    }
  }

  /// URL firmada temporal del certificado
  Future<String> urlCertificado(String path) => _repository.urlDocumento(path);
}
