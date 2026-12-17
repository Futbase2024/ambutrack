import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Archivo de la hoja de control de farmacia (PDF o foto) que se lee con IA
class DocumentoControlFarmacia {
  const DocumentoControlFarmacia({required this.mediaType, required this.bytes, this.nombre});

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

/// Fila de la hoja tal como la leyó la IA
class FilaControlFarmacia extends Equatable {
  const FilaControlFarmacia({
    required this.seccion,
    required this.nombre,
    this.caducidades = const <String>[],
    this.total,
    this.productoId,
    this.pagina = 0,
    this.dudosa = false,
  });

  final String seccion;
  final String nombre;

  /// Fechas tal cual en la hoja ("M/AA")
  final List<String> caducidades;

  /// Unidades de la columna TOTAL (null si estaba vacía o no se leyó)
  final int? total;

  /// Producto del catálogo que propone la IA
  final String? productoId;
  final int pagina;
  final bool dudosa;

  @override
  List<Object?> get props => <Object?>[seccion, nombre, caducidades, total, productoId, pagina, dudosa];
}

/// Resultado de leer la hoja con IA
class LecturaControlFarmaciaEntity extends Equatable {
  const LecturaControlFarmaciaEntity({required this.filas, this.avisos = const <String>[], this.paginas = 0});

  final List<FilaControlFarmacia> filas;
  final List<String> avisos;
  final int paginas;

  @override
  List<Object?> get props => <Object?>[filas, avisos, paginas];
}

/// Producto del catálogo para elegir a mano en la revisión
class ProductoFarmaciaEntity extends Equatable {
  const ProductoFarmaciaEntity({required this.id, required this.nombre, this.categoria});

  final String id;
  final String nombre;
  final String? categoria;

  @override
  List<Object?> get props => <Object?>[id, nombre, categoria];
}

/// Producto de la hoja de control con lo que hay ahora en el almacén
class EstadoControlFarmaciaEntity extends Equatable {
  const EstadoControlFarmaciaEntity({
    required this.productoId,
    required this.nombre,
    required this.seccion,
    required this.orden,
    required this.cantidad,
    this.nombreHoja,
    this.caducidades = const <DateTime>[],
  });

  final String productoId;
  final String nombre;
  final String seccion;
  final int orden;
  final String? nombreHoja;
  final int cantidad;

  /// Caducidades vigentes, de la más cercana a la más lejana
  final List<DateTime> caducidades;

  @override
  List<Object?> get props => <Object?>[productoId, nombre, seccion, orden, nombreHoja, cantidad, caducidades];
}

/// Línea que se manda a grabar en una revisión
class LineaRevisionFarmaciaInput extends Equatable {
  const LineaRevisionFarmaciaInput({
    required this.productoId,
    required this.seccion,
    required this.orden,
    required this.cantidad,
    this.nombreHoja,
    this.caducidades = const <DateTime>[],
  });

  final String productoId;
  final String seccion;
  final int orden;
  final String? nombreHoja;
  final int cantidad;
  final List<DateTime> caducidades;

  @override
  List<Object?> get props => <Object?>[productoId, seccion, orden, nombreHoja, cantidad, caducidades];
}

/// Origen de una revisión
enum OrigenRevisionFarmacia {
  importacion('importacion', 'Hoja importada'),
  manual('manual', 'Recuento manual');

  const OrigenRevisionFarmacia(this.valor, this.etiqueta);

  final String valor;
  final String etiqueta;

  static OrigenRevisionFarmacia desde(String? v) =>
      v == importacion.valor ? OrigenRevisionFarmacia.importacion : OrigenRevisionFarmacia.manual;
}

/// Revisión de farmacia ya grabada (cabecera)
class RevisionFarmaciaEntity extends Equatable {
  const RevisionFarmaciaEntity({
    required this.id,
    required this.fecha,
    required this.createdAt,
    required this.revisadoPorNombre,
    required this.origen,
    this.almacenNombre,
    this.documentoNombre,
    this.observaciones,
    this.nLineas = 0,
    this.nAjustes = 0,
    this.nFaltas = 0,
  });

  final String id;
  final DateTime fecha;
  final DateTime createdAt;
  final String revisadoPorNombre;
  final OrigenRevisionFarmacia origen;
  final String? almacenNombre;
  final String? documentoNombre;
  final String? observaciones;
  final int nLineas;
  final int nAjustes;
  final int nFaltas;

  @override
  List<Object?> get props => <Object?>[id, fecha, createdAt, revisadoPorNombre, origen, nLineas, nAjustes, nFaltas];
}

/// Línea de una revisión grabada
class RevisionFarmaciaLineaEntity extends Equatable {
  const RevisionFarmaciaLineaEntity({
    required this.productoId,
    required this.productoNombre,
    required this.seccion,
    required this.orden,
    required this.cantidadAnterior,
    required this.cantidadContada,
    this.nombreHoja,
    this.caducidades = const <DateTime>[],
    this.ajustada = false,
  });

  final String productoId;
  final String productoNombre;
  final String seccion;
  final int orden;
  final String? nombreHoja;
  final List<DateTime> caducidades;
  final int cantidadAnterior;
  final int cantidadContada;
  final bool ajustada;

  /// Nombre a mostrar: el de la hoja si lo hay, si no el del catálogo
  String get nombreVisible => nombreHoja ?? productoNombre;

  @override
  List<Object?> get props =>
      <Object?>[productoId, seccion, orden, nombreHoja, caducidades, cantidadAnterior, cantidadContada, ajustada];
}

/// Resumen que devuelve la grabación de una revisión
class ResultadoRevisionFarmacia extends Equatable {
  const ResultadoRevisionFarmacia({required this.revisionId, this.lineas = 0, this.ajustes = 0, this.faltas = 0});

  final String revisionId;
  final int lineas;
  final int ajustes;
  final int faltas;

  @override
  List<Object?> get props => <Object?>[revisionId, lineas, ajustes, faltas];
}
