import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/incidencias_servicio_repository.dart';

/// IDs de los traslados del histórico que tuvieron alguna incidencia de servicio
///
/// Si la consulta falla se queda vacío: el histórico se sigue viendo, solo
/// sin la marca "Con incidencia".
class HistoricoIncidenciasCubit extends Cubit<Set<String>> {
  HistoricoIncidenciasCubit(this._repository) : super(const <String>{});

  final IncidenciasServicioRepository _repository;

  /// Margen por si la incidencia se reportó de madrugada o en otra zona horaria
  static const Duration _margen = Duration(days: 1);

  Future<void> cargar({required DateTime desde, required DateTime hasta}) async {
    try {
      final List<IncidenciaTrasladoEntity> lista = await _repository.getByRangoFechas(
        desde: desde.subtract(_margen),
        hasta: hasta.add(const Duration(days: 1) + _margen),
      );
      if (isClosed) return;
      emit(lista.map((IncidenciaTrasladoEntity i) => i.trasladoId).toSet());
    } catch (e) {
      debugPrint('⚠️ [HistoricoIncidenciasCubit] $e');
      if (!isClosed) emit(const <String>{});
    }
  }
}
