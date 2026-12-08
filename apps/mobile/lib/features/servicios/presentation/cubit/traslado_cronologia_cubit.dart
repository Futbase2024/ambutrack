import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../domain/repositories/traslados_repository.dart';

/// Cronología del traslado: cada cambio de estado con su hora
/// (tabla `historial_estados_traslado`, la escribe solo el trigger).
///
/// Estado: lista en orden cronológico (más antiguo primero). Vacía mientras
/// carga o si falla (sin cobertura): la tarjeta simplemente no se pinta.
class TrasladoCronologiaCubit extends Cubit<List<HistorialEstadoEntity>> {
  TrasladoCronologiaCubit(this._repository) : super(const <HistorialEstadoEntity>[]);

  final TrasladosRepository _repository;

  /// Último "id|estado" cargado: solo se recarga cuando cambia el estado
  String? _clave;

  Future<void> cargar(TrasladoEntity t) async {
    final String clave = '${t.id}|${t.estado}';
    if (clave == _clave) return;
    _clave = clave;

    try {
      final List<HistorialEstadoEntity> historial = await _repository.getHistorialEstados(t.id);
      if (isClosed) return;
      emit(ordenar(historial));
    } catch (e) {
      _clave = null; // Se reintentará en el siguiente refresco
      debugPrint('⚠️ [TrasladoCronologiaCubit] No se pudo cargar la cronología: $e');
    }
  }

  /// Más antiguo primero (el datasource lo devuelve al revés)
  @visibleForTesting
  static List<HistorialEstadoEntity> ordenar(List<HistorialEstadoEntity> historial) =>
      List<HistorialEstadoEntity>.of(historial)
        ..sort((HistorialEstadoEntity a, HistorialEstadoEntity b) => a.fechaCambio.compareTo(b.fechaCambio));
}
