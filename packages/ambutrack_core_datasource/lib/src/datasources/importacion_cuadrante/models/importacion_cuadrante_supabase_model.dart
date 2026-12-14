import '../entities/importacion_cuadrante_entity.dart';

int _entero(Object? v) => v is num ? v.toInt() : (num.tryParse(v?.toString() ?? '')?.toInt() ?? 0);

String? _texto(Object? v) {
  final String? s = v?.toString();
  return (s == null || s.trim().isEmpty) ? null : s;
}

DateTime? _instante(Object? v) => DateTime.tryParse(v?.toString() ?? '')?.toLocal();

/// Fila de `importaciones_cuadrante`
class ImportacionCuadranteSupabaseModel {
  const ImportacionCuadranteSupabaseModel(this.json);

  factory ImportacionCuadranteSupabaseModel.fromJson(Map<String, dynamic> json) =>
      ImportacionCuadranteSupabaseModel(json);

  final Map<String, dynamic> json;

  static const String select =
      'id, anio, mes, archivo_nombre, hoja, num_personas, num_turnos, num_ausencias, '
      'num_turnos_sustituidos, estado, created_at, deshecha_at';

  ImportacionCuadranteEntity toEntity() => ImportacionCuadranteEntity(
        id: json['id']?.toString() ?? '',
        anio: _entero(json['anio']),
        mes: _entero(json['mes']),
        archivoNombre: _texto(json['archivo_nombre']),
        hoja: _texto(json['hoja']),
        numPersonas: _entero(json['num_personas']),
        numTurnos: _entero(json['num_turnos']),
        numAusencias: _entero(json['num_ausencias']),
        numTurnosSustituidos: _entero(json['num_turnos_sustituidos']),
        estado: EstadoImportacionCuadrante.fromValor(_texto(json['estado'])),
        createdAt: _instante(json['created_at']) ?? DateTime.now(),
        deshechaAt: _instante(json['deshecha_at']),
      );
}

/// Respuesta jsonb de `fn_importar_cuadrante`
class ResultadoImportacionCuadranteSupabaseModel {
  const ResultadoImportacionCuadranteSupabaseModel(this.json);

  final Map<String, dynamic> json;

  ResultadoImportacionCuadrante toEntity() => ResultadoImportacionCuadrante(
        id: json['id']?.toString() ?? '',
        turnos: _entero(json['turnos']),
        ausencias: _entero(json['ausencias']),
        turnosSustituidos: _entero(json['turnos_sustituidos']),
      );
}

/// Fila de `plantillas_turnos` o `tipos_ausencia` con código
class CodigoCuadranteSupabaseModel {
  const CodigoCuadranteSupabaseModel(this.json);

  final Map<String, dynamic> json;

  static const String selectPlantilla = 'id, codigo, nombre, color';
  static const String selectAusencia = 'id, codigo, nombre';

  CodigoCuadranteEntity toEntity() => CodigoCuadranteEntity(
        codigo: json['codigo']?.toString() ?? '',
        id: json['id']?.toString() ?? '',
        nombre: json['nombre']?.toString() ?? '',
        color: _texto(json['color']),
      );
}

/// Respuesta de la edge function `leer-cuadrante-imagen`
class LecturaImagenCuadranteModel {
  const LecturaImagenCuadranteModel(this.json);

  final Map<String, dynamic> json;

  static int? _positivo(Object? v) {
    final int n = _entero(v);
    return n > 0 ? n : null;
  }

  static List<Map<String, dynamic>> _lista(Object? v) =>
      v is List ? v.whereType<Map<String, dynamic>>().toList() : const <Map<String, dynamic>>[];

  static FilaLeidaImagenEntity _fila(Map<String, dynamic> f) => FilaLeidaImagenEntity(
        numero: _entero(f['numero']),
        nombre: f['nombre']?.toString().trim() ?? '',
        codigos: f['codigos'] is List
            ? (f['codigos'] as List<dynamic>).map((Object? c) => c?.toString() ?? '').toList()
            : const <String>[],
        diasDudosos: f['dias_dudosos'] is List
            ? (f['dias_dudosos'] as List<dynamic>).map(_entero).where((int d) => d > 0).toSet()
            : const <int>{},
      );

  LecturaImagenCuadranteEntity toEntity() => LecturaImagenCuadranteEntity(
        anio: _positivo(json['anio']),
        mes: _positivo(json['mes']),
        numeroDias: _entero(json['numero_dias']),
        filas: _lista(json['filas']).map(_fila).toList(),
        avisos: json['avisos'] is List
            ? (json['avisos'] as List<dynamic>).map((Object? a) => a.toString()).toList()
            : const <String>[],
        modelo: _texto(json['modelo']),
      );
}

/// Fila de `tpersonal` reducida
class PersonaImportableSupabaseModel {
  const PersonaImportableSupabaseModel(this.json);

  final Map<String, dynamic> json;

  static const String select = 'id, nombre, apellidos, activo';

  PersonaImportableEntity toEntity() => PersonaImportableEntity(
        id: json['id']?.toString() ?? '',
        nombreCompleto: '${json['nombre'] ?? ''} ${json['apellidos'] ?? ''}'.trim(),
        activo: json['activo'] != false,
      );
}

/// Fila de `tvehiculos`
class VehiculoImportableSupabaseModel {
  const VehiculoImportableSupabaseModel(this.json);

  final Map<String, dynamic> json;

  static const String select = 'id, matricula, estado';

  VehiculoImportableEntity toEntity() => VehiculoImportableEntity(
        id: json['id']?.toString() ?? '',
        matricula: _texto(json['matricula']) ?? '',
        estado: _texto(json['estado']),
      );
}

/// Fila de `turnos` con vehículo
class TurnoVehiculoSupabaseModel {
  const TurnoVehiculoSupabaseModel(this.json);

  final Map<String, dynamic> json;

  static const String select = 'idPersonal, idVehiculo, fechaInicio';

  TurnoVehiculoEntity toEntity() => TurnoVehiculoEntity(
        idPersonal: json['idPersonal']?.toString() ?? '',
        idVehiculo: json['idVehiculo']?.toString() ?? '',
        fechaInicio: _instante(json['fechaInicio']) ?? DateTime(2000),
      );
}
