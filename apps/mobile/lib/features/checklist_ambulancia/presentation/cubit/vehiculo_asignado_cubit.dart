import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/services/vehiculo_cache_service.dart';
import '../../domain/repositories/checklist_repository.dart';

/// Estado de la resolución del vehículo asignado al usuario
sealed class VehiculoAsignadoState {
  const VehiculoAsignadoState();
}

/// Buscando el vehículo asignado (caché o Supabase)
final class VehiculoAsignadoBuscando extends VehiculoAsignadoState {
  const VehiculoAsignadoBuscando();
}

/// Búsqueda terminada. [vehiculoId] es null si no hay vehículo asignado hoy
final class VehiculoAsignadoResuelto extends VehiculoAsignadoState {
  const VehiculoAsignadoResuelto(this.vehiculoId);

  final String? vehiculoId;
}

/// Cubit que resuelve el vehículo asignado hoy al personal autenticado
///
/// Centraliza el acceso al [ChecklistRepository] que antes hacían
/// directamente las páginas de Checklist y Caducidades.
/// Estados sin Equatable a propósito: cada `emit` notifica siempre.
class VehiculoAsignadoCubit extends Cubit<VehiculoAsignadoState> {
  VehiculoAsignadoCubit({required ChecklistRepository repository})
      : _repository = repository,
        super(const VehiculoAsignadoBuscando());

  final ChecklistRepository _repository;

  /// Busca el vehículo asignado: primero en caché, después en el repositorio.
  ///
  /// Si [personalId] es null (usuario sin datos de personal) no hay vehículo.
  Future<void> buscar(String? personalId) async {
    emit(const VehiculoAsignadoBuscando());

    if (personalId == null) {
      emit(const VehiculoAsignadoResuelto(null));
      return;
    }

    // Intentar obtener vehículo desde caché primero
    final VehiculoCacheService cache = VehiculoCacheService.instance;
    String? vehiculoId = cache.getVehiculoAsignado(personalId);

    // Si no está en caché, consultar al repository
    if (vehiculoId == null) {
      try {
        vehiculoId = await _repository.getVehiculoAsignadoHoy(personalId);
        // Guardar en caché (si es null solo limpia la entrada)
        cache.setVehiculoAsignado(personalId, vehiculoId);
      } catch (e) {
        debugPrint('❌ Error al obtener vehículo asignado: $e');
      }
    }

    if (!isClosed) {
      emit(VehiculoAsignadoResuelto(vehiculoId));
    }
  }

  /// Fija un vehículo elegido manualmente por el usuario
  void seleccionarManual(String vehiculoId) {
    emit(VehiculoAsignadoResuelto(vehiculoId));
  }

  /// Obtiene los vehículos activos de la empresa para la selección manual.
  ///
  /// Propaga la excepción para que la UI muestre el error traducido.
  Future<List<VehiculoEntity>> obtenerVehiculosEmpresa(String empresaId) {
    return _repository.getTodosVehiculos(empresaId);
  }
}
