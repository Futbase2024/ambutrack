import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'trafico_diario_state.freezed.dart';

/// Estados del BLoC de Tráfico Diario (Planificación de Traslados)
@freezed
sealed class TraficoDiarioState with _$TraficoDiarioState {
  /// Estado inicial
  const factory TraficoDiarioState.initial() = _Initial;

  /// Cargando traslados
  const factory TraficoDiarioState.loading() = _Loading;

  /// Traslados cargados exitosamente
  const factory TraficoDiarioState.loaded({
    required List<TrasladoEntity> traslados,
    @Default('') String searchQuery,
    String? estadoFilter,
    String? centroFilter,
    @Default(false) bool isRefreshing,
    @Default(false) bool isGenerating,
    DateTime? trasladosGeneradosHasta,

    /// Error de la última acción (asignar, etc.) para avisar sin perder la rejilla.
    /// Se limpia al emitir el siguiente estado.
    String? errorAccion,
  }) = _Loaded;

  /// Error al cargar traslados
  const factory TraficoDiarioState.error({
    required String message,
  }) = _Error;
}
