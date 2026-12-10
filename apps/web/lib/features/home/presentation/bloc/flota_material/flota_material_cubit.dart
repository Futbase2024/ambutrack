import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/flota_material/flota_material_state.dart';
import 'package:ambutrack_web/features/vehiculos/its/domain/repositories/its_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Carga los datos de las tarjetas de ITS y de solicitudes de reposición.
///
/// Cada carga es independiente: si una falla, la otra se muestra igualmente.
class FlotaMaterialCubit extends Cubit<FlotaMaterialState> {
  FlotaMaterialCubit(this._itsRepository, this._reposicionRepository) : super(const FlotaMaterialState());

  final ItsRepository _itsRepository;
  final ReposicionRepository _reposicionRepository;

  Future<void> cargar({required bool its, required bool solicitudes}) async {
    await Future.wait<void>(<Future<void>>[if (its) _cargarIts(), if (solicitudes) _cargarSolicitudes()]);
  }

  Future<void> _cargarIts() async {
    try {
      final List<ItsEstadoVehiculoEntity> flota = await _itsRepository.getEstadoFlota();
      if (isClosed) {
        return;
      }
      emit(_copia(its: ItsResumenDashboard.desde(flota), errorIts: false));
    } catch (e) {
      debugPrint('⚠️ FlotaMaterialCubit: error cargando ITS: $e');
      if (!isClosed) {
        emit(_copia(its: state.its, errorIts: true));
      }
    }
  }

  Future<void> _cargarSolicitudes() async {
    try {
      final List<SolicitudReposicionEntity> pendientes = await _reposicionRepository.getSolicitudes(
        estado: EstadoSolicitudReposicion.pendiente,
        limite: 1000,
      );
      if (isClosed) {
        return;
      }
      emit(_copia(solicitudes: pendientes.length, errorSolicitudes: false));
    } catch (e) {
      debugPrint('⚠️ FlotaMaterialCubit: error cargando solicitudes de reposición: $e');
      if (!isClosed) {
        emit(_copia(errorSolicitudes: true));
      }
    }
  }

  FlotaMaterialState _copia({ItsResumenDashboard? its, int? solicitudes, bool? errorIts, bool? errorSolicitudes}) {
    return FlotaMaterialState(
      its: its ?? state.its,
      solicitudesPendientes: solicitudes ?? state.solicitudesPendientes,
      errorIts: errorIts ?? state.errorIts,
      errorSolicitudes: errorSolicitudes ?? state.errorSolicitudes,
    );
  }
}
