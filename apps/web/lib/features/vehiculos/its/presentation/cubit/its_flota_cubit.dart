import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/vehiculos/its/domain/repositories/its_repository.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_flota_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Mensaje apto para el usuario a partir de un error del módulo ITS
String itsMensajeError(Object e) => e is VehiculoItsException ? e.mensaje : e.toString();

/// Carga el estado de la ITS de toda la flota
class ItsFlotaCubit extends Cubit<ItsFlotaState> {
  ItsFlotaCubit(this._repository) : super(const ItsFlotaState());

  final ItsRepository _repository;

  Future<void> cargar() async {
    emit(state.copyWith(carga: ItsFlotaCarga.cargando));
    try {
      final List<ItsEstadoVehiculoEntity> flota = await _repository.getEstadoFlota();
      debugPrint('✅ ItsFlotaCubit: ${flota.length} vehículos');
      emit(ItsFlotaState(carga: ItsFlotaCarga.cargado, flota: flota));
    } catch (e) {
      emit(state.copyWith(carga: ItsFlotaCarga.error, error: itsMensajeError(e)));
    }
  }
}
