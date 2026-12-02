import '../entities/control_horario_accion_entity.dart';

/// Serialización JSON de `control_horario_acciones` (sin codegen)
class ControlHorarioAccionSupabaseModel {
  const ControlHorarioAccionSupabaseModel._();

  static ControlHorarioAccionEntity fromJson(Map<String, dynamic> json) {
    final dynamic datos = json['datos'];
    return ControlHorarioAccionEntity(
      id: json['id'] as String,
      personalId: json['personal_id'] as String,
      fecha: DateTime.parse(json['fecha'] as String),
      accion: AccionControlHorario.desde(json['accion'] as String),
      motivo: (json['motivo'] as String?) ?? '',
      tipoIncidencia: json['tipo_incidencia'] as String?,
      registroId: json['registro_id'] as String?,
      datos: datos is Map<String, dynamic> ? datos : null,
      usuarioId: json['usuario_id'] as String?,
      usuarioNombre: json['usuario_nombre'] as String?,
      createdAt: json['created_at'] == null ? null : DateTime.tryParse(json['created_at'] as String),
    );
  }

  /// JSON para INSERT (id, usuario_id y created_at los pone la BD)
  static Map<String, dynamic> toInsertJson(ControlHorarioAccionEntity e) {
    final DateTime f = e.fecha;
    return <String, dynamic>{
      'personal_id': e.personalId,
      'fecha': '${f.year.toString().padLeft(4, '0')}-${f.month.toString().padLeft(2, '0')}-'
          '${f.day.toString().padLeft(2, '0')}',
      'accion': e.accion.valor,
      'motivo': e.motivo.trim(),
      'tipo_incidencia': e.tipoIncidencia,
      'registro_id': e.registroId,
      'datos': e.datos,
      'usuario_nombre': e.usuarioNombre,
    };
  }
}
