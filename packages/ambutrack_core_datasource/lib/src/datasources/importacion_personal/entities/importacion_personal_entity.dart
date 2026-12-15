import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Archivo del listado de personal (PDF o foto) que se lee con IA
class DocumentoListadoPersonal {
  const DocumentoListadoPersonal({required this.mediaType, required this.bytes, this.nombre});

  final String mediaType;
  final Uint8List bytes;
  final String? nombre;

  /// Tipo MIME admitido según la extensión del archivo, o null si no se admite
  static String? mediaTypeDe(String nombreArchivo) {
    final String ext = nombreArchivo.split('.').last.toLowerCase();
    return switch (ext) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
  }
}

/// Fila del listado tal como se leyó (nombre y apellidos ya separados)
class FilaListadoPersonal extends Equatable {
  const FilaListadoPersonal({
    required this.nombre,
    required this.apellidos,
    this.codigo = '',
    this.dni = '',
    this.direccion = '',
    this.codigoPostal = '',
    this.poblacion = '',
    this.telefono1 = '',
    this.telefono2 = '',
    this.email = '',
    this.nass = '',
    this.pagina = 0,
    this.dudosa = false,
  });

  /// Código del trabajador en el programa de origen
  final String codigo;
  final String nombre;
  final String apellidos;
  final String dni;
  final String direccion;
  final String codigoPostal;
  final String poblacion;
  final String telefono1;
  final String telefono2;
  final String email;
  final String nass;

  /// Página del PDF (1..n), 0 si no aplica
  final int pagina;

  /// La IA no está segura de algún dato de la fila
  final bool dudosa;

  String get nombreCompleto => '$nombre $apellidos'.trim();

  FilaListadoPersonal copyWith({
    String? nombre,
    String? apellidos,
    String? dni,
    String? direccion,
    String? codigoPostal,
    String? poblacion,
    String? telefono1,
    String? telefono2,
    String? email,
    String? nass,
    bool? dudosa,
  }) {
    return FilaListadoPersonal(
      codigo: codigo,
      nombre: nombre ?? this.nombre,
      apellidos: apellidos ?? this.apellidos,
      dni: dni ?? this.dni,
      direccion: direccion ?? this.direccion,
      codigoPostal: codigoPostal ?? this.codigoPostal,
      poblacion: poblacion ?? this.poblacion,
      telefono1: telefono1 ?? this.telefono1,
      telefono2: telefono2 ?? this.telefono2,
      email: email ?? this.email,
      nass: nass ?? this.nass,
      pagina: pagina,
      dudosa: dudosa ?? this.dudosa,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        codigo,
        nombre,
        apellidos,
        dni,
        direccion,
        codigoPostal,
        poblacion,
        telefono1,
        telefono2,
        email,
        nass,
        pagina,
        dudosa,
      ];
}

/// Respuesta de la edge function `leer-listado-personal`
class LecturaListadoPersonalEntity extends Equatable {
  const LecturaListadoPersonalEntity({required this.filas, this.avisos = const <String>[], this.paginas = 0});

  final List<FilaListadoPersonal> filas;
  final List<String> avisos;
  final int paginas;

  @override
  List<Object?> get props => <Object?>[filas, avisos, paginas];
}

/// Ficha de `tpersonal` de la empresa, con los datos que se pueden completar
class PersonalExistenteEntity extends Equatable {
  const PersonalExistenteEntity({
    required this.id,
    required this.nombre,
    required this.apellidos,
    this.dni,
    this.nass,
    this.direccion,
    this.codigoPostal,
    this.telefono,
    this.movil,
    this.email,
    this.tienePoblacion = false,
    this.activo = true,
  });

  final String id;
  final String nombre;
  final String apellidos;
  final String? dni;
  final String? nass;
  final String? direccion;
  final String? codigoPostal;
  final String? telefono;
  final String? movil;
  final String? email;
  final bool tienePoblacion;
  final bool activo;

  String get nombreCompleto => '$nombre $apellidos'.trim();

  @override
  List<Object?> get props =>
      <Object?>[
        id,
        nombre,
        apellidos,
        dni,
        nass,
        direccion,
        codigoPostal,
        telefono,
        movil,
        email,
        tienePoblacion,
        activo,
      ];
}

/// Qué hacer con una persona del listado
enum AccionImportacionPersonal {
  /// Nueva ficha
  crear('crear'),

  /// Rellenar solo los campos vacíos de una ficha que ya existe
  completar('completar');

  const AccionImportacionPersonal(this.valor);

  final String valor;
}

/// Persona que se manda a `fn_importar_personal`
class PersonaImportarEntity extends Equatable {
  const PersonaImportarEntity({
    required this.accion,
    required this.nombre,
    required this.apellidos,
    this.personalId,
    this.dni,
    this.nass,
    this.direccion,
    this.codigoPostal,
    this.poblacion,
    this.telefono,
    this.movil,
    this.email,
  });

  final AccionImportacionPersonal accion;

  /// Ficha a completar (solo con [AccionImportacionPersonal.completar])
  final String? personalId;
  final String nombre;
  final String apellidos;
  final String? dni;
  final String? nass;
  final String? direccion;
  final String? codigoPostal;

  /// Nombre de la población; la RPC la busca por nombre o código postal
  final String? poblacion;
  final String? telefono;
  final String? movil;
  final String? email;

  @override
  List<Object?> get props => <Object?>[
        accion,
        personalId,
        nombre,
        apellidos,
        dni,
        nass,
        direccion,
        codigoPostal,
        poblacion,
        telefono,
        movil,
        email,
      ];
}

/// Persona que la RPC no grabó y por qué
class OmitidoImportacionPersonal extends Equatable {
  const OmitidoImportacionPersonal({required this.nombre, required this.motivo});

  final String nombre;
  final String motivo;

  @override
  List<Object?> get props => <Object?>[nombre, motivo];
}

/// Respuesta de `fn_importar_personal`
class ResultadoImportacionPersonal extends Equatable {
  const ResultadoImportacionPersonal({
    required this.creados,
    required this.completados,
    this.sinPoblacion = 0,
    this.omitidos = const <OmitidoImportacionPersonal>[],
  });

  final int creados;
  final int completados;

  /// Personas con población que no se encontró en el catálogo
  final int sinPoblacion;
  final List<OmitidoImportacionPersonal> omitidos;

  @override
  List<Object?> get props => <Object?>[creados, completados, sinPoblacion, omitidos];
}
