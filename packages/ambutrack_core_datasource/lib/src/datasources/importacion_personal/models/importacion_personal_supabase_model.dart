import '../entities/importacion_personal_entity.dart';

int _entero(Object? v) => v is num ? v.toInt() : (num.tryParse(v?.toString() ?? '')?.toInt() ?? 0);

String _cadena(Object? v) => v?.toString().trim() ?? '';

String? _texto(Object? v) {
  final String s = _cadena(v);
  return s.isEmpty ? null : s;
}

/// Fila de la edge function `leer-listado-personal`
class FilaListadoPersonalModel {
  const FilaListadoPersonalModel(this.json);

  final Map<String, dynamic> json;

  FilaListadoPersonal toEntity() => FilaListadoPersonal(
        codigo: _cadena(json['codigo']),
        nombre: _cadena(json['nombre']).toUpperCase(),
        apellidos: _cadena(json['apellidos']).toUpperCase(),
        dni: _cadena(json['dni']),
        direccion: _cadena(json['direccion']),
        codigoPostal: _cadena(json['codigo_postal']),
        poblacion: _cadena(json['poblacion']),
        telefono1: _cadena(json['telefono_1']),
        telefono2: _cadena(json['telefono_2']),
        email: _cadena(json['email']),
        nass: _cadena(json['nass']),
        pagina: _entero(json['pagina']),
        dudosa: json['dudosa'] == true,
      );
}

/// Respuesta completa de `leer-listado-personal`
class LecturaListadoPersonalModel {
  const LecturaListadoPersonalModel(this.json);

  final Map<String, dynamic> json;

  LecturaListadoPersonalEntity toEntity() {
    final Object? filas = json['filas'];
    final Object? avisos = json['avisos'];
    return LecturaListadoPersonalEntity(
      filas: filas is List
          ? filas
              .whereType<Map<String, dynamic>>()
              .map((Map<String, dynamic> f) => FilaListadoPersonalModel(f).toEntity())
              .where((FilaListadoPersonal f) => f.nombreCompleto.isNotEmpty)
              .toList()
          : const <FilaListadoPersonal>[],
      avisos: avisos is List ? avisos.map((Object? a) => a.toString()).toList() : const <String>[],
      paginas: _entero(json['paginas']),
    );
  }
}

/// Ficha de `tpersonal` para emparejar con el listado
class PersonalExistenteSupabaseModel {
  const PersonalExistenteSupabaseModel(this.json);

  final Map<String, dynamic> json;

  static const String select =
      'id, nombre, apellidos, dni, nass, direccion, codigo_postal, telefono, movil, email, poblacion_id, activo';

  PersonalExistenteEntity toEntity() => PersonalExistenteEntity(
        id: _cadena(json['id']),
        nombre: _cadena(json['nombre']),
        apellidos: _cadena(json['apellidos']),
        dni: _texto(json['dni']),
        nass: _texto(json['nass']),
        direccion: _texto(json['direccion']),
        codigoPostal: _texto(json['codigo_postal']),
        telefono: _texto(json['telefono']),
        movil: _texto(json['movil']),
        email: _texto(json['email']),
        tienePoblacion: json['poblacion_id'] != null,
        activo: json['activo'] != false,
      );
}

/// Persona a grabar, en el formato que espera `fn_importar_personal`
class PersonaImportarSupabaseModel {
  const PersonaImportarSupabaseModel(this.entity);

  final PersonaImportarEntity entity;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'accion': entity.accion.valor,
        'personal_id': entity.personalId,
        'nombre': entity.nombre,
        'apellidos': entity.apellidos,
        'dni': entity.dni,
        'nass': entity.nass,
        'direccion': entity.direccion,
        'codigo_postal': entity.codigoPostal,
        'poblacion': entity.poblacion,
        'telefono': entity.telefono,
        'movil': entity.movil,
        'email': entity.email,
      };
}

/// Respuesta de `fn_importar_personal`
class ResultadoImportacionPersonalModel {
  const ResultadoImportacionPersonalModel(this.json);

  final Map<String, dynamic> json;

  ResultadoImportacionPersonal toEntity() {
    final Object? omitidos = json['omitidos'];
    return ResultadoImportacionPersonal(
      creados: _entero(json['creados']),
      completados: _entero(json['completados']),
      sinPoblacion: _entero(json['sin_poblacion']),
      omitidos: omitidos is List
          ? omitidos
              .whereType<Map<String, dynamic>>()
              .map(
                (Map<String, dynamic> o) =>
                    OmitidoImportacionPersonal(nombre: _cadena(o['nombre']), motivo: _cadena(o['motivo'])),
              )
              .toList()
          : const <OmitidoImportacionPersonal>[],
    );
  }
}
