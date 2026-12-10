import '../entities/cuadrante_jefatura_entity.dart';
import '../entities/fichaje_jefatura_entity.dart';
import '../entities/personal_estado_entity.dart';
import '../entities/resumen_jefe_personal_entity.dart';
import '../entities/solicitud_personal_entity.dart';

/// Lectura tolerante de los JSON de las RPC `fn_jp_*`
class _Json {
  const _Json(this.data);

  final Map<String, dynamic> data;

  String texto(String k) => data[k]?.toString() ?? '';
  String? textoONulo(String k) {
    final String? v = data[k]?.toString();
    return (v == null || v.trim().isEmpty) ? null : v;
  }

  int entero(String k) => enteroONulo(k) ?? 0;
  int? enteroONulo(String k) {
    final Object? v = data[k];
    return v is num ? v.toInt() : int.tryParse(v?.toString() ?? '');
  }

  bool booleano(String k) => data[k] == true;
  DateTime? fecha(String k) => DateTime.tryParse(data[k]?.toString() ?? '');

  List<Map<String, dynamic>> lista(String k) {
    final Object? v = data[k];
    return v is List ? v.whereType<Map<String, dynamic>>().toList() : const <Map<String, dynamic>>[];
  }
}

/// Modelo de `fn_jp_solicitudes`
class SolicitudPersonalSupabaseModel {
  const SolicitudPersonalSupabaseModel(this.json);

  factory SolicitudPersonalSupabaseModel.fromJson(Map<String, dynamic> json) => SolicitudPersonalSupabaseModel(json);

  final Map<String, dynamic> json;

  SolicitudPersonalEntity toEntity() {
    final _Json j = _Json(json);
    return SolicitudPersonalEntity(
      tipo: TipoSolicitudPersonal.desde(j.textoONulo('tipo')),
      id: j.texto('id'),
      personalId: j.texto('personal_id'),
      personalNombre: j.texto('personal_nombre'),
      categoria: j.textoONulo('categoria'),
      motivoNombre: j.textoONulo('motivo_nombre') ?? 'Ausencia',
      fechaInicio: j.fecha('fecha_inicio') ?? DateTime.now(),
      fechaFin: j.fecha('fecha_fin') ?? DateTime.now(),
      dias: j.enteroONulo('dias'),
      estado: EstadoSolicitudPersonal.desde(j.textoONulo('estado')),
      motivo: j.textoONulo('motivo'),
      observaciones: j.textoONulo('observaciones'),
      tieneDocumento: j.booleano('tiene_documento'),
      esPropia: j.booleano('es_propia'),
      solicitadaAt: j.fecha('solicitada_at'),
      resueltaAt: j.fecha('resuelta_at'),
    );
  }
}

/// Modelo de `fn_jp_estado_personal`
class PersonalEstadoSupabaseModel {
  const PersonalEstadoSupabaseModel(this.json);

  factory PersonalEstadoSupabaseModel.fromJson(Map<String, dynamic> json) => PersonalEstadoSupabaseModel(json);

  final Map<String, dynamic> json;

  PersonalEstadoEntity toEntity() {
    final _Json j = _Json(json);
    return PersonalEstadoEntity(
      personalId: j.texto('personal_id'),
      nombre: j.texto('nombre'),
      apellidos: j.textoONulo('apellidos'),
      categoria: j.textoONulo('categoria'),
      telefono: j.textoONulo('telefono'),
      email: j.textoONulo('email'),
      estado: EstadoPersonalHoy.desde(j.textoONulo('estado')),
      detalle: j.textoONulo('detalle'),
      esPropio: j.booleano('es_propio'),
    );
  }
}

/// Modelo de `fn_jp_fichajes`
class FichajeJefaturaSupabaseModel {
  const FichajeJefaturaSupabaseModel(this.json);

  factory FichajeJefaturaSupabaseModel.fromJson(Map<String, dynamic> json) => FichajeJefaturaSupabaseModel(json);

  final Map<String, dynamic> json;

  FichajeJefaturaEntity toEntity() {
    final _Json j = _Json(json);
    return FichajeJefaturaEntity(
      id: j.texto('id'),
      tipo: TipoFichajeJefatura.desde(j.textoONulo('tipo')),
      personalId: j.texto('personal_id'),
      personalNombre: j.textoONulo('personal_nombre'),
      vehiculoMatricula: j.textoONulo('vehiculo_matricula'),
      inicioAt: j.fecha('inicio_at') ?? DateTime.now(),
      finPrevisto: j.fecha('fin_previsto'),
      minutosExceso: j.enteroONulo('minutos_exceso'),
      motivoFueraBase: j.textoONulo('motivo_fuera_base'),
      distanciaBaseM: j.enteroONulo('distancia_base_m'),
      esPropio: j.booleano('es_propio'),
    );
  }
}

/// Modelo de una franja de `fn_jp_cuadrante`
class CoberturaFranjaSupabaseModel {
  const CoberturaFranjaSupabaseModel(this.json);

  factory CoberturaFranjaSupabaseModel.fromJson(Map<String, dynamic> json) => CoberturaFranjaSupabaseModel(json);

  final Map<String, dynamic> json;

  CoberturaFranjaEntity toEntity() {
    final _Json j = _Json(json);
    return CoberturaFranjaEntity(
      franja: FranjaTurno.desde(j.textoONulo('franja')),
      requerido: j.entero('requerido'),
      cubierto: j.entero('cubierto'),
      turnos: j.lista('turnos').map((Map<String, dynamic> t) {
        final _Json tj = _Json(t);
        return TurnoCuadranteEntity(
          nombre: tj.texto('nombre'),
          categoria: tj.textoONulo('categoria'),
          horaInicio: tj.textoONulo('hora_inicio'),
          horaFin: tj.textoONulo('hora_fin'),
          matricula: tj.textoONulo('matricula'),
          ausente: tj.booleano('ausente'),
        );
      }).toList(),
    );
  }
}

/// Documento con caducidad (resumen y ficha)
DocumentoPersonalCaducidadEntity documentoCaducidadDesdeJson(Map<String, dynamic> json) {
  final _Json j = _Json(json);
  return DocumentoPersonalCaducidadEntity(
    documento: j.textoONulo('documento') ?? 'Documento',
    personalNombre: j.textoONulo('personal_nombre'),
    fechaCaducidad: j.fecha('fecha_caducidad'),
  );
}

/// Modelo de `fn_jp_ficha_personal`
class FichaPersonalJefaturaSupabaseModel {
  const FichaPersonalJefaturaSupabaseModel(this.json);

  factory FichaPersonalJefaturaSupabaseModel.fromJson(Map<String, dynamic> json) =>
      FichaPersonalJefaturaSupabaseModel(json);

  final Map<String, dynamic> json;

  FichaPersonalJefaturaEntity toEntity() {
    final _Json j = _Json(json);
    return FichaPersonalJefaturaEntity(
      fichajes: j.lista('fichajes').map((Map<String, dynamic> f) {
        final _Json fj = _Json(f);
        return RegistroFichajeEntity(
          tipo: fj.texto('tipo'),
          fechaHora: fj.fecha('fecha_hora') ?? DateTime.now(),
          matricula: fj.textoONulo('matricula'),
          manual: fj.booleano('manual'),
        );
      }).toList(),
      documentos: j.lista('documentos').map(documentoCaducidadDesdeJson).toList(),
    );
  }
}

/// Modelo de `fn_jp_resumen`
class ResumenJefePersonalSupabaseModel {
  const ResumenJefePersonalSupabaseModel(this.json);

  factory ResumenJefePersonalSupabaseModel.fromJson(Map<String, dynamic> json) =>
      ResumenJefePersonalSupabaseModel(json);

  final Map<String, dynamic> json;

  ResumenJefePersonalEntity toEntity() {
    final _Json j = _Json(json);
    return ResumenJefePersonalEntity(
      pendientes: j.entero('pendientes'),
      fichados: j.entero('fichados'),
      ausentes: j.entero('ausentes'),
      huecos: j.entero('huecos'),
      cobertura: j.lista('cobertura').map((Map<String, dynamic> c) => CoberturaFranjaSupabaseModel(c).toEntity()).toList(),
      fichajes: j.lista('fichajes').map((Map<String, dynamic> f) => FichajeJefaturaSupabaseModel(f).toEntity()).toList(),
      solicitudes:
          j.lista('solicitudes').map((Map<String, dynamic> s) => SolicitudPersonalSupabaseModel(s).toEntity()).toList(),
      documentos: j.lista('documentos').map(documentoCaducidadDesdeJson).toList(),
    );
  }
}
