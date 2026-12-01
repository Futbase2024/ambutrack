import '../entities/preferencia_rejilla_entity.dart';

/// DTO de la tabla `user_grid_preferences`
class PreferenciaRejillaSupabaseModel {
  const PreferenciaRejillaSupabaseModel({required this.gridKey, required this.config, this.updatedAt});

  factory PreferenciaRejillaSupabaseModel.fromJson(Map<String, dynamic> json) {
    final Object? config = json['config'];
    return PreferenciaRejillaSupabaseModel(
      gridKey: json['grid_key'] as String,
      config: config is Map<String, dynamic> ? config : <String, dynamic>{},
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }

  factory PreferenciaRejillaSupabaseModel.fromEntity(PreferenciaRejillaEntity entity) {
    return PreferenciaRejillaSupabaseModel(gridKey: entity.gridKey, config: entity.config);
  }

  final String gridKey;
  final Map<String, dynamic> config;
  final DateTime? updatedAt;

  /// Fila para upsert (el `user_id` lo pone la base de datos con `auth.uid()`)
  Map<String, dynamic> toJson() => <String, dynamic>{
        'grid_key': gridKey,
        'config': config,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  PreferenciaRejillaEntity toEntity() =>
      PreferenciaRejillaEntity(gridKey: gridKey, config: config, updatedAt: updatedAt);
}
