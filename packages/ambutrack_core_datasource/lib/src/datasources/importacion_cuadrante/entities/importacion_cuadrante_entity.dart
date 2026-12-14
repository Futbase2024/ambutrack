import 'package:equatable/equatable.dart';

/// Estado de una importación del cuadrante
enum EstadoImportacionCuadrante {
  aplicada,
  deshecha;

  static EstadoImportacionCuadrante fromValor(String? valor) =>
      valor == 'deshecha' ? EstadoImportacionCuadrante.deshecha : EstadoImportacionCuadrante.aplicada;
}

/// Fila de `importaciones_cuadrante` (historial)
class ImportacionCuadranteEntity extends Equatable {
  const ImportacionCuadranteEntity({
    required this.id,
    required this.anio,
    required this.mes,
    required this.estado,
    required this.createdAt,
    this.archivoNombre,
    this.hoja,
    this.numPersonas = 0,
    this.numTurnos = 0,
    this.numAusencias = 0,
    this.numTurnosSustituidos = 0,
    this.deshechaAt,
  });

  final String id;
  final int anio;
  final int mes;
  final String? archivoNombre;
  final String? hoja;
  final int numPersonas;
  final int numTurnos;
  final int numAusencias;
  final int numTurnosSustituidos;
  final EstadoImportacionCuadrante estado;
  final DateTime createdAt;
  final DateTime? deshechaAt;

  bool get aplicada => estado == EstadoImportacionCuadrante.aplicada;

  @override
  List<Object?> get props => <Object?>[
        id,
        anio,
        mes,
        archivoNombre,
        hoja,
        numPersonas,
        numTurnos,
        numAusencias,
        numTurnosSustituidos,
        estado,
        createdAt,
        deshechaAt,
      ];
}

/// Respuesta de `fn_importar_cuadrante`
class ResultadoImportacionCuadrante extends Equatable {
  const ResultadoImportacionCuadrante({
    required this.id,
    required this.turnos,
    required this.ausencias,
    required this.turnosSustituidos,
  });

  final String id;
  final int turnos;
  final int ausencias;
  final int turnosSustituidos;

  @override
  List<Object?> get props => <Object?>[id, turnos, ausencias, turnosSustituidos];
}

/// Persona de la empresa que se puede emparejar con un nombre de la hoja
class PersonaImportableEntity extends Equatable {
  const PersonaImportableEntity({required this.id, required this.nombreCompleto, this.activo = true});

  final String id;
  final String nombreCompleto;
  final bool activo;

  @override
  List<Object?> get props => <Object?>[id, nombreCompleto, activo];
}

/// Código corto del cuadrante con su plantilla o tipo de ausencia
class CodigoCuadranteEntity extends Equatable {
  const CodigoCuadranteEntity({required this.codigo, required this.id, required this.nombre, this.color});

  final String codigo;

  /// id de `plantillas_turnos` o de `tipos_ausencia`
  final String id;
  final String nombre;

  /// Color en hexadecimal guardado en la plantilla ("#1E40AF")
  final String? color;

  @override
  List<Object?> get props => <Object?>[codigo, id, nombre, color];
}

/// Todo lo que el asistente necesita para interpretar la hoja
class DatosImportacionCuadrante extends Equatable {
  const DatosImportacionCuadrante({
    required this.codigosTurno,
    required this.codigosAusencia,
    required this.alias,
    required this.personal,
    this.vehiculos = const <VehiculoImportableEntity>[],
  });

  final List<CodigoCuadranteEntity> codigosTurno;
  final List<CodigoCuadranteEntity> codigosAusencia;

  /// Alias normalizado → id de personal
  final Map<String, String> alias;
  final List<PersonaImportableEntity> personal;

  /// Vehículos de la empresa (incluidos los de baja, para poder nombrarlos)
  final List<VehiculoImportableEntity> vehiculos;

  @override
  List<Object?> get props => <Object?>[codigosTurno, codigosAusencia, alias, personal, vehiculos];
}

/// Vehículo que se puede asignar a los turnos importados
class VehiculoImportableEntity extends Equatable {
  const VehiculoImportableEntity({required this.id, required this.matricula, this.estado});

  final String id;
  final String matricula;

  /// `activo`, `reparacion` o `baja`
  final String? estado;

  bool get deBaja => estado == 'baja';
  bool get enReparacion => estado == 'reparacion';

  @override
  List<Object?> get props => <Object?>[id, matricula, estado];
}

/// Turno anterior de una persona con el vehículo que llevó (para proponer el habitual)
class TurnoVehiculoEntity extends Equatable {
  const TurnoVehiculoEntity({required this.idPersonal, required this.idVehiculo, required this.fechaInicio});

  final String idPersonal;
  final String idVehiculo;
  final DateTime fechaInicio;

  @override
  List<Object?> get props => <Object?>[idPersonal, idVehiculo, fechaInicio];
}

/// Imagen (foto o captura) del cuadrante para leer con IA
class ImagenCuadrante extends Equatable {
  const ImagenCuadrante({required this.mediaType, required this.bytes, this.nombre});

  /// `image/jpeg`, `image/png` o `image/webp`
  final String mediaType;
  final List<int> bytes;
  final String? nombre;

  /// Tipo MIME a partir de la extensión del archivo (null si no se admite)
  static String? mediaTypeDe(String nombreArchivo) {
    final String ext = nombreArchivo.split('.').last.toLowerCase();
    return switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
  }

  @override
  List<Object?> get props => <Object?>[mediaType, bytes.length, nombre];
}

/// Fila leída de la imagen por la edge function `leer-cuadrante-imagen`
class FilaLeidaImagenEntity extends Equatable {
  const FilaLeidaImagenEntity({
    required this.numero,
    required this.nombre,
    required this.codigos,
    this.diasDudosos = const <int>{},
  });

  /// Número de la fila en la hoja (0 si no se ve)
  final int numero;
  final String nombre;

  /// Un código por día desde el día 1 ('' = vacío)
  final List<String> codigos;

  /// Días cuya lectura no es segura
  final Set<int> diasDudosos;

  @override
  List<Object?> get props => <Object?>[numero, nombre, codigos, diasDudosos];
}

/// Resultado de leer el cuadrante de una imagen con IA
class LecturaImagenCuadranteEntity extends Equatable {
  const LecturaImagenCuadranteEntity({
    required this.numeroDias,
    required this.filas,
    this.anio,
    this.mes,
    this.avisos = const <String>[],
    this.modelo,
  });

  final int? anio;
  final int? mes;
  final int numeroDias;
  final List<FilaLeidaImagenEntity> filas;

  /// Problemas generales de la imagen detectados por la IA
  final List<String> avisos;
  final String? modelo;

  @override
  List<Object?> get props => <Object?>[anio, mes, numeroDias, filas, avisos, modelo];
}

/// Parámetros de `fn_importar_cuadrante` (las filas ya vienen en el formato de la RPC)
class SolicitudImportacionCuadrante extends Equatable {
  const SolicitudImportacionCuadrante({
    required this.anio,
    required this.mes,
    required this.personalIds,
    required this.turnos,
    required this.ausencias,
    this.archivoNombre,
    this.hoja,
    this.alias = const <Map<String, dynamic>>[],
  });

  final int anio;
  final int mes;
  final String? archivoNombre;
  final String? hoja;
  final List<String> personalIds;

  /// [{id_personal, fecha, plantilla_id}]
  final List<Map<String, dynamic>> turnos;

  /// [{id_personal, id_tipo_ausencia, fecha_inicio, fecha_fin, anio_imputacion?}]
  final List<Map<String, dynamic>> ausencias;

  /// [{alias, id_personal}]
  final List<Map<String, dynamic>> alias;

  Map<String, dynamic> toRpcParams() => <String, dynamic>{
        'p_anio': anio,
        'p_mes': mes,
        'p_archivo': archivoNombre,
        'p_hoja': hoja,
        'p_personal': personalIds,
        'p_turnos': turnos,
        'p_ausencias': ausencias,
        'p_alias': alias,
      };

  @override
  List<Object?> get props => <Object?>[anio, mes, archivoNombre, hoja, personalIds, turnos, ausencias, alias];
}
