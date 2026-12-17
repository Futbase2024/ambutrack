import '../entities/orden_reparacion_enums.dart';
import '../entities/taller_entities.dart';

/// Modelo de una fila de `fn_taller_historial_orden`
class CambioEstadoOrdenSupabaseModel {
  const CambioEstadoOrdenSupabaseModel(this.json);

  factory CambioEstadoOrdenSupabaseModel.fromJson(Map<String, dynamic> json) => CambioEstadoOrdenSupabaseModel(json);

  final Map<String, dynamic> json;

  CambioEstadoOrdenEntity toEntity() {
    final String? usuario = json['usuario_nombre']?.toString().trim();
    return CambioEstadoOrdenEntity(
      estado: EstadoOrdenReparacion.fromString(json['estado']?.toString()),
      fecha: DateTime.tryParse(json['fecha']?.toString() ?? '')?.toLocal() ?? DateTime.now(),
      usuarioNombre: (usuario == null || usuario.isEmpty) ? null : usuario,
    );
  }
}

/// Modelo de una fila de `fn_taller_mecanicos`
class MecanicoTallerSupabaseModel {
  const MecanicoTallerSupabaseModel(this.json);

  factory MecanicoTallerSupabaseModel.fromJson(Map<String, dynamic> json) => MecanicoTallerSupabaseModel(json);

  final Map<String, dynamic> json;

  MecanicoTallerEntity toEntity() {
    return MecanicoTallerEntity(
      id: json['id']?.toString() ?? '',
      nombre: (json['nombre']?.toString() ?? '').toUpperCase(),
      esMecanico: json['rol']?.toString() == 'mecanico',
    );
  }
}
