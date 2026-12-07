import 'package:json_annotation/json_annotation.dart';

import '../entities/motivo_incidencia_traslado_entity.dart';

part 'motivo_incidencia_traslado_supabase_model.g.dart';

/// DTO de la tabla `tmotivos_incidencia_traslado`
@JsonSerializable()
class MotivoIncidenciaTrasladoSupabaseModel {
  const MotivoIncidenciaTrasladoSupabaseModel({
    required this.id,
    required this.codigo,
    required this.mensaje,
    this.requiereNota = false,
    this.orden = 0,
    this.activo = true,
  });

  factory MotivoIncidenciaTrasladoSupabaseModel.fromJson(Map<String, dynamic> json) =>
      _$MotivoIncidenciaTrasladoSupabaseModelFromJson(json);

  factory MotivoIncidenciaTrasladoSupabaseModel.fromEntity(MotivoIncidenciaTrasladoEntity entity) {
    return MotivoIncidenciaTrasladoSupabaseModel(
      id: entity.id,
      codigo: entity.codigo,
      mensaje: entity.mensaje,
      requiereNota: entity.requiereNota,
      orden: entity.orden,
      activo: entity.activo,
    );
  }

  final String id;
  final String codigo;
  final String mensaje;

  @JsonKey(name: 'requiere_nota')
  final bool requiereNota;
  final int orden;
  final bool activo;

  Map<String, dynamic> toJson() => _$MotivoIncidenciaTrasladoSupabaseModelToJson(this);

  /// JSON para insertar/actualizar (sin `id` vacío: lo genera la BD)
  Map<String, dynamic> toWriteJson() {
    final Map<String, dynamic> json = toJson();
    if (id.isEmpty) json.remove('id');
    return json;
  }

  MotivoIncidenciaTrasladoEntity toEntity() {
    return MotivoIncidenciaTrasladoEntity(
      id: id,
      codigo: codigo,
      mensaje: mensaje,
      requiereNota: requiereNota,
      orden: orden,
      activo: activo,
    );
  }
}
