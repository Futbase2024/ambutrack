import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../checklist_ambulancia/data/services/vehiculo_cache_service.dart';
import '../../../checklist_ambulancia/domain/repositories/checklist_repository.dart';
import '../../../checklist_ambulancia/domain/services/checklist_resumen.dart';

/// ¿Está hecho hoy el checklist pre-servicio del vehículo asignado?
///
/// Estado: `true` hecho, `false` pendiente, `null` sin vehículo, cargando o
/// error (en esos casos no se avisa para no molestar con falsos pendientes).
class ChecklistHoyCubit extends Cubit<bool?> {
  ChecklistHoyCubit(this._repository) : super(null);

  final ChecklistRepository _repository;

  Future<void> cargar(String personalId) async {
    try {
      final String? vehiculoId = await _vehiculoAsignado(personalId);
      if (vehiculoId == null) {
        _emitir(null);
        return;
      }
      final ChecklistVehiculoEntity? ultimo =
          await _repository.getUltimoChecklist(vehiculoId, ChecklistResumen.tipoDiario);
      final List<ChecklistVehiculoEntity> lista =
          ultimo == null ? const <ChecklistVehiculoEntity>[] : <ChecklistVehiculoEntity>[ultimo];
      _emitir(ChecklistResumen.deHoy(lista, DateTime.now()) != null);
    } catch (e) {
      debugPrint('⚠️ [ChecklistHoyCubit] No se pudo comprobar el checklist de hoy: $e');
      _emitir(null);
    }
  }

  Future<String?> _vehiculoAsignado(String personalId) async {
    final VehiculoCacheService cache = VehiculoCacheService.instance;
    final String? enCache = cache.getVehiculoAsignado(personalId);
    if (enCache != null) {
      return enCache;
    }
    final String? vehiculoId = await _repository.getVehiculoAsignadoHoy(personalId);
    cache.setVehiculoAsignado(personalId, vehiculoId);
    return vehiculoId;
  }

  void _emitir(bool? hecho) {
    if (!isClosed) {
      emit(hecho);
    }
  }
}
