import '../entities/encuesta_satisfaccion_entity.dart';
import '../entities/informe_satisfaccion_entity.dart';

String? _texto(Object? v) {
  final String? s = v?.toString();
  return (s == null || s.trim().isEmpty) ? null : s;
}

/// Fecha de tipo DATE: día local sin conversión de zona
DateTime? _dia(Object? v) => DateTime.tryParse(v?.toString() ?? '');

DateTime? _instante(Object? v) => DateTime.tryParse(v?.toString() ?? '')?.toLocal();

int _entero(Object? v) => v is num ? v.toInt() : (num.tryParse(v?.toString() ?? '')?.toInt() ?? 0);

int? _enteroNulo(Object? v) => v == null ? null : _entero(v);

double? _decimal(Object? v) => v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');

Map<String, dynamic> _mapa(Object? v) => v is Map<String, dynamic> ? v : const <String, dynamic>{};

List<Map<String, dynamic>> _lista(Object? v) =>
    v is List ? v.whereType<Map<String, dynamic>>().toList() : const <Map<String, dynamic>>[];

/// Fila de `encuestas_satisfaccion`
class EncuestaSatisfaccionSupabaseModel {
  const EncuestaSatisfaccionSupabaseModel(this.json);

  factory EncuestaSatisfaccionSupabaseModel.fromJson(Map<String, dynamic> json) =>
      EncuestaSatisfaccionSupabaseModel(json);

  final Map<String, dynamic> json;

  static const String select =
      'id, traslado_id, vehiculo_id, fecha_servicio, rechazada, respondida_por, puntualidad, trato, confort, '
      'limpieza, valoracion_global, recomendacion, comentario, created_at';

  EncuestaSatisfaccionEntity toEntity() => EncuestaSatisfaccionEntity(
    id: json['id']?.toString() ?? '',
    trasladoId: json['traslado_id']?.toString() ?? '',
    vehiculoId: _texto(json['vehiculo_id']),
    fechaServicio: _dia(json['fecha_servicio']) ?? DateTime.now(),
    rechazada: json['rechazada'] == true,
    respondidaPor: RespondidaPor.fromValor(_texto(json['respondida_por'])),
    puntualidad: _enteroNulo(json['puntualidad']),
    trato: _enteroNulo(json['trato']),
    confort: _enteroNulo(json['confort']),
    limpieza: _enteroNulo(json['limpieza']),
    valoracionGlobal: _enteroNulo(json['valoracion_global']),
    recomendacion: _enteroNulo(json['recomendacion']),
    comentario: _texto(json['comentario']),
    createdAt: _instante(json['created_at']),
  );
}

/// JSON devuelto por `fn_informe_satisfaccion`
class InformeSatisfaccionSupabaseModel {
  const InformeSatisfaccionSupabaseModel(this.json);

  factory InformeSatisfaccionSupabaseModel.fromJson(Map<String, dynamic> json) =>
      InformeSatisfaccionSupabaseModel(json);

  final Map<String, dynamic> json;

  InformeSatisfaccionEntity toEntity() => InformeSatisfaccionEntity(
    resumen: _resumen(_mapa(json['resumen'])),
    porMes: _lista(json['por_mes']).map(_mes).toList(),
    porVehiculo: _lista(json['por_vehiculo']).map(_vehiculo).toList(),
    comentarios: _lista(json['comentarios']).map(_comentario).toList(),
  );

  static ResumenSatisfaccion _resumen(Map<String, dynamic> j) => ResumenSatisfaccion(
    trasladosFinalizados: _entero(j['traslados_finalizados']),
    encuestas: _entero(j['encuestas']),
    rechazadas: _entero(j['rechazadas']),
    mediaGlobal: _decimal(j['media_global']),
    mediaPuntualidad: _decimal(j['media_puntualidad']),
    mediaTrato: _decimal(j['media_trato']),
    mediaConfort: _decimal(j['media_confort']),
    mediaLimpieza: _decimal(j['media_limpieza']),
    promotores: _entero(j['promotores']),
    pasivos: _entero(j['pasivos']),
    detractores: _entero(j['detractores']),
    respondidasPaciente: _entero(j['respondidas_paciente']),
    respondidasAcompanante: _entero(j['respondidas_acompanante']),
  );

  static GrupoSatisfaccion _mes(Map<String, dynamic> j) {
    final String mes = j['mes']?.toString() ?? '';
    return GrupoSatisfaccion(
      clave: mes,
      etiqueta: mes,
      finalizados: _entero(j['finalizados']),
      encuestas: _entero(j['encuestas']),
      rechazadas: _entero(j['rechazadas']),
      mediaGlobal: _decimal(j['media_global']),
      promotores: _entero(j['promotores']),
      detractores: _entero(j['detractores']),
    );
  }

  static GrupoSatisfaccion _vehiculo(Map<String, dynamic> j) => GrupoSatisfaccion(
    clave: _texto(j['vehiculo_id']) ?? 'sin_vehiculo',
    etiqueta: _texto(j['matricula'])?.toUpperCase() ?? 'SIN VEHÍCULO',
    finalizados: _entero(j['finalizados']),
    encuestas: _entero(j['encuestas']),
    rechazadas: _entero(j['rechazadas']),
    mediaGlobal: _decimal(j['media_global']),
    mediaPuntualidad: _decimal(j['media_puntualidad']),
    mediaTrato: _decimal(j['media_trato']),
    mediaConfort: _decimal(j['media_confort']),
    mediaLimpieza: _decimal(j['media_limpieza']),
    promotores: _entero(j['promotores']),
    detractores: _entero(j['detractores']),
  );

  static ComentarioSatisfaccion _comentario(Map<String, dynamic> j) => ComentarioSatisfaccion(
    id: j['id']?.toString() ?? '',
    comentario: j['comentario']?.toString() ?? '',
    fechaServicio: _dia(j['fecha_servicio']),
    matricula: _texto(j['matricula'])?.toUpperCase(),
    valoracionGlobal: _enteroNulo(j['valoracion_global']),
    recomendacion: _enteroNulo(j['recomendacion']),
    respondidaPor: RespondidaPor.fromValor(_texto(j['respondida_por'])),
    createdAt: _instante(j['created_at']),
  );
}
