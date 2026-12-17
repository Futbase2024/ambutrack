import '../entities/control_farmacia_entity.dart';

int _entero(Object? v) => v is num ? v.toInt() : (num.tryParse(v?.toString() ?? '')?.toInt() ?? 0);

String _cadena(Object? v) => v?.toString().trim() ?? '';

String? _texto(Object? v) {
  final String s = _cadena(v);
  return s.isEmpty ? null : s;
}

List<DateTime> _fechas(Object? v) => v is List
    ? (v.map((Object? d) => DateTime.tryParse(d?.toString() ?? '')).whereType<DateTime>().toList()..sort())
    : const <DateTime>[];

String _fechaIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Respuesta de la edge function `leer-control-farmacia`
class LecturaControlFarmaciaModel {
  const LecturaControlFarmaciaModel(this.json);

  final Map<String, dynamic> json;

  LecturaControlFarmaciaEntity toEntity() {
    final Object? filas = json['filas'];
    final Object? avisos = json['avisos'];
    return LecturaControlFarmaciaEntity(
      filas: filas is List
          ? filas
              .whereType<Map<String, dynamic>>()
              .map(_fila)
              .where((FilaControlFarmacia f) => f.nombre.isNotEmpty)
              .toList()
          : const <FilaControlFarmacia>[],
      avisos: avisos is List ? avisos.map((Object? a) => a.toString()).toList() : const <String>[],
      paginas: _entero(json['paginas']),
    );
  }

  static FilaControlFarmacia _fila(Map<String, dynamic> j) {
    final Object? cads = j['caducidades'];
    final Object? total = j['total'];
    return FilaControlFarmacia(
      seccion: _cadena(j['seccion']).toUpperCase(),
      nombre: _cadena(j['nombre']).toUpperCase(),
      caducidades: cads is List
          ? cads.map((Object? c) => _cadena(c)).where((String c) => c.isNotEmpty).toList()
          : const <String>[],
      total: total is num ? total.toInt() : null,
      productoId: _texto(j['producto_id']),
      pagina: _entero(j['pagina']),
      dudosa: j['dudosa'] == true,
    );
  }
}

/// Producto del catálogo (`productos`)
class ProductoFarmaciaSupabaseModel {
  const ProductoFarmaciaSupabaseModel(this.json);

  static const String select = 'id, nombre, categoria';

  final Map<String, dynamic> json;

  ProductoFarmaciaEntity toEntity() => ProductoFarmaciaEntity(
        id: _cadena(json['id']),
        nombre: _cadena(json['nombre']),
        categoria: _texto(json['categoria']),
      );
}

/// Fila de la RPC `fn_farmacia_estado_control`
class EstadoControlFarmaciaModel {
  const EstadoControlFarmaciaModel(this.json);

  final Map<String, dynamic> json;

  EstadoControlFarmaciaEntity toEntity() => EstadoControlFarmaciaEntity(
        productoId: _cadena(json['producto_id']),
        nombre: _cadena(json['nombre']),
        seccion: _cadena(json['seccion']),
        orden: _entero(json['orden']),
        nombreHoja: _texto(json['nombre_hoja']),
        cantidad: _entero(json['cantidad']),
        caducidades: _fechas(json['caducidades']),
      );
}

/// Línea que se manda a `fn_registrar_revision_farmacia`
class LineaRevisionFarmaciaModel {
  const LineaRevisionFarmaciaModel(this.linea);

  final LineaRevisionFarmaciaInput linea;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'producto_id': linea.productoId,
        'seccion': linea.seccion,
        'orden': linea.orden,
        'nombre_hoja': linea.nombreHoja,
        'cantidad': linea.cantidad,
        'caducidades': linea.caducidades.map(_fechaIso).toList(),
      };
}

/// Cabecera de `farmacia_revisiones` (con el nombre del almacén)
class RevisionFarmaciaSupabaseModel {
  const RevisionFarmaciaSupabaseModel(this.json);

  static const String select = 'id, fecha, created_at, revisado_por_nombre, origen, documento_nombre, '
      'observaciones, n_lineas, n_ajustes, n_faltas, almacenes(nombre)';

  final Map<String, dynamic> json;

  RevisionFarmaciaEntity toEntity() {
    final Object? almacen = json['almacenes'];
    return RevisionFarmaciaEntity(
      id: _cadena(json['id']),
      fecha: DateTime.tryParse(_cadena(json['fecha'])) ?? DateTime.now(),
      createdAt: DateTime.tryParse(_cadena(json['created_at']))?.toLocal() ?? DateTime.now(),
      revisadoPorNombre: _cadena(json['revisado_por_nombre']),
      origen: OrigenRevisionFarmacia.desde(_texto(json['origen'])),
      almacenNombre: almacen is Map ? _texto(almacen['nombre']) : null,
      documentoNombre: _texto(json['documento_nombre']),
      observaciones: _texto(json['observaciones']),
      nLineas: _entero(json['n_lineas']),
      nAjustes: _entero(json['n_ajustes']),
      nFaltas: _entero(json['n_faltas']),
    );
  }
}

/// Línea de `farmacia_revision_lineas` (con el nombre del producto)
class RevisionFarmaciaLineaSupabaseModel {
  const RevisionFarmaciaLineaSupabaseModel(this.json);

  static const String select = 'producto_id, seccion, orden, nombre_hoja, caducidades, cantidad_anterior, '
      'cantidad_contada, ajustada, productos(nombre)';

  final Map<String, dynamic> json;

  RevisionFarmaciaLineaEntity toEntity() {
    final Object? producto = json['productos'];
    return RevisionFarmaciaLineaEntity(
      productoId: _cadena(json['producto_id']),
      productoNombre: producto is Map ? _cadena(producto['nombre']) : '',
      seccion: _cadena(json['seccion']),
      orden: _entero(json['orden']),
      nombreHoja: _texto(json['nombre_hoja']),
      caducidades: _fechas(json['caducidades']),
      cantidadAnterior: _entero(json['cantidad_anterior']),
      cantidadContada: _entero(json['cantidad_contada']),
      ajustada: json['ajustada'] == true,
    );
  }
}

/// Respuesta de `fn_registrar_revision_farmacia`
class ResultadoRevisionFarmaciaModel {
  const ResultadoRevisionFarmaciaModel(this.json);

  final Map<String, dynamic> json;

  ResultadoRevisionFarmacia toEntity() => ResultadoRevisionFarmacia(
        revisionId: _cadena(json['revision_id']),
        lineas: _entero(json['lineas']),
        ajustes: _entero(json['ajustes']),
        faltas: _entero(json['faltas']),
      );
}
