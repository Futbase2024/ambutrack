import '../entities/alerta_mantenimiento_entity.dart';

/// Conversión JSON (Supabase) → [AlertaMantenimientoEntity].
///
/// Espera la fila de `talertas_mantenimiento` con los joins
/// `tvehiculos(matricula)` y `gestor:usuarios!gestionada_por(nombre, apellidos)`.
/// Solo lectura: las alertas se escriben desde funciones de la BD.
class AlertaMantenimientoSupabaseModel {
  const AlertaMantenimientoSupabaseModel(this.json);

  final Map<String, dynamic> json;

  static const String select = '*, tvehiculos(matricula), gestor:usuarios!gestionada_por(nombre, apellidos)';

  factory AlertaMantenimientoSupabaseModel.fromJson(Map<String, dynamic> json) =>
      AlertaMantenimientoSupabaseModel(json);

  static DateTime? _fecha(Object? v) => v == null ? null : DateTime.tryParse(v as String);

  static Map<String, String> _datos(Object? v) {
    if (v is! Map) {
      return const <String, String>{};
    }
    return <String, String>{
      for (final MapEntry<dynamic, dynamic> e in v.entries) '${e.key}': '${e.value ?? '-'}',
    };
  }

  static String? _nombreGestor(Object? v) {
    if (v is! Map) {
      return null;
    }
    final String nombre = '${v['nombre'] ?? ''} ${v['apellidos'] ?? ''}'.trim();
    return nombre.isEmpty ? null : nombre.toUpperCase();
  }

  AlertaMantenimientoEntity toEntity() {
    final Object? vehiculo = json['tvehiculos'];
    return AlertaMantenimientoEntity(
      id: json['id'] as String,
      tipo: TipoAlertaMantenimiento.fromString(json['tipo'] as String?),
      severidad: SeveridadAlertaMantenimiento.fromString(json['severidad'] as String?),
      estado: EstadoAlertaMantenimiento.fromString(json['estado'] as String?),
      detalle: json['detalle'] as String? ?? '',
      dias: (json['dias'] as num?)?.toInt() ?? 0,
      esPlazo: json['es_plazo'] as bool? ?? false,
      vehiculoId: json['vehiculo_id'] as String?,
      vehiculoMatricula: vehiculo is Map ? vehiculo['matricula'] as String? : null,
      entidadId: json['entidad_id'] as String?,
      fechaLimite: _fecha(json['fecha_limite']),
      datos: _datos(json['datos']),
      pospuestaHasta: _fecha(json['pospuesta_hasta']),
      nota: json['nota'] as String?,
      gestionadaPor: json['gestionada_por'] as String?,
      gestionadaPorNombre: _nombreGestor(json['gestor']),
      gestionadaAt: _fecha(json['gestionada_at']),
      primeraDeteccion: _fecha(json['primera_deteccion']) ?? DateTime.now(),
      ultimaDeteccion: _fecha(json['ultima_deteccion']),
      resueltaAt: _fecha(json['resuelta_at']),
    );
  }
}
