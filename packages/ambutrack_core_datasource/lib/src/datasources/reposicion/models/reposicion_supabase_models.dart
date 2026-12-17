import '../entities/botella_oxigeno_entity.dart';
import '../entities/lote_vehiculo_entity.dart';
import '../entities/pedido_reposicion_entity.dart';
import '../entities/solicitud_reposicion_entity.dart';

String? _texto(Object? v) {
  final String? s = v?.toString();
  return (s == null || s.trim().isEmpty) ? null : s;
}

/// Fecha de tipo DATE: día local sin conversión de zona
DateTime? _dia(Object? v) => DateTime.tryParse(v?.toString() ?? '');

DateTime? _instante(Object? v) => DateTime.tryParse(v?.toString() ?? '')?.toLocal();

int _entero(Object? v) => v is num ? v.toInt() : (num.tryParse(v?.toString() ?? '')?.toInt() ?? 0);

Map<String, dynamic> _mapa(Object? v) => v is Map<String, dynamic> ? v : const <String, dynamic>{};

/// Fila de `stock_vehiculo_lotes`
class LoteVehiculoSupabaseModel {
  const LoteVehiculoSupabaseModel(this.json);

  factory LoteVehiculoSupabaseModel.fromJson(Map<String, dynamic> json) => LoteVehiculoSupabaseModel(json);

  final Map<String, dynamic> json;

  static const String select = 'id, stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_at';

  LoteVehiculoEntity toEntity() => LoteVehiculoEntity(
    id: json['id']?.toString() ?? '',
    stockVehiculoId: json['stock_vehiculo_id']?.toString() ?? '',
    lote: _texto(json['lote']),
    fechaCaducidad: _dia(json['fecha_caducidad']),
    cantidad: _entero(json['cantidad']),
    updatedAt: _instante(json['updated_at']),
  );
}

/// Fila de `stock` (almacén) con el nombre del almacén embebido
class LoteAlmacenSupabaseModel {
  const LoteAlmacenSupabaseModel(this.json, {required this.esFefo});

  final Map<String, dynamic> json;
  final bool esFefo;

  static const String select =
      'id, id_almacen, id_producto, lote, fecha_caducidad, cantidad_actual, cantidad_reservada, created_at, '
      'almacenes(nombre)';

  int get disponible => _entero(json['cantidad_actual']) - _entero(json['cantidad_reservada']);

  LoteAlmacenEntity toEntity() => LoteAlmacenEntity(
    stockId: json['id']?.toString() ?? '',
    almacenId: json['id_almacen']?.toString() ?? '',
    productoId: json['id_producto']?.toString() ?? '',
    almacenNombre: _texto(_mapa(json['almacenes'])['nombre']),
    lote: _texto(json['lote']),
    fechaCaducidad: _dia(json['fecha_caducidad']),
    disponible: disponible,
    esFefo: esFefo,
  );
}

/// Fila de `solicitudes_reposicion` con vehículo, producto y lote embebidos
class SolicitudReposicionSupabaseModel {
  const SolicitudReposicionSupabaseModel(this.json);

  factory SolicitudReposicionSupabaseModel.fromJson(Map<String, dynamic> json) =>
      SolicitudReposicionSupabaseModel(json);

  final Map<String, dynamic> json;

  static const String select =
      '*, productos(nombre), tvehiculos(matricula, numero_interno), '
      'lote:stock_vehiculo_lotes(lote, fecha_caducidad), prep:stock!prep_stock_id(lote)';

  SolicitudReposicionEntity toEntity() {
    final Map<String, dynamic> vehiculo = _mapa(json['tvehiculos']);
    final Map<String, dynamic> lote = _mapa(json['lote']);
    return SolicitudReposicionEntity(
      id: json['id']?.toString() ?? '',
      vehiculoId: json['vehiculo_id']?.toString() ?? '',
      matricula: _texto(vehiculo['matricula'])?.toUpperCase(),
      numeroInterno: _texto(vehiculo['numero_interno']),
      productoId: json['producto_id']?.toString() ?? '',
      productoNombre: _texto(_mapa(json['productos'])['nombre']),
      stockVehiculoId: _texto(json['stock_vehiculo_id']),
      loteVehiculoId: _texto(json['lote_vehiculo_id']),
      loteVehiculo: _texto(lote['lote']),
      loteFechaCaducidad: _dia(lote['fecha_caducidad']),
      cantidad: _entero(json['cantidad']),
      causa: CausaReposicion.desde(json['causa']?.toString()),
      observaciones: _texto(json['observaciones']),
      estado: EstadoSolicitudReposicion.desde(json['estado']?.toString()),
      solicitadoPor: json['solicitado_por']?.toString() ?? '',
      resueltoPor: _texto(json['resuelto_por']),
      resueltaAt: _instante(json['resuelta_at']),
      motivoRechazo: _texto(json['motivo_rechazo']),
      pedidoId: _texto(json['pedido_id']),
      notaResolucion: _texto(json['nota_resolucion']),
      prepStockId: _texto(json['prep_stock_id']),
      prepCantidad: json['prep_cantidad'] == null ? null : _entero(json['prep_cantidad']),
      prepLote: _texto(_mapa(json['prep'])['lote']),
      preparadaAt: _instante(json['preparada_at']),
      createdAt: _instante(json['created_at']) ?? DateTime.now(),
    );
  }
}

List<LineaResultadoReposicion> _lineasResultado(Object? v, {required bool creadas}) {
  if (v is! List) {
    return const <LineaResultadoReposicion>[];
  }
  return v.whereType<Map<String, dynamic>>().map((Map<String, dynamic> j) {
    final int? cantidad = j['cantidad'] == null ? null : _entero(j['cantidad']);
    return LineaResultadoReposicion(
      producto: _texto(j['producto']) ?? 'MATERIAL',
      cantidad: cantidad,
      solicitudId: creadas ? _texto(j['id']) : null,
      motivo: _texto(j['motivo']),
    );
  }).toList();
}

/// Respuesta de `fn_solicitar_reposicion_pedido`
class ResultadoPedidoSupabaseModel {
  const ResultadoPedidoSupabaseModel(this.json);

  final Map<String, dynamic> json;

  ResultadoPedidoReposicion toEntity() => ResultadoPedidoReposicion(
    pedidoId: _texto(json['pedido_id']),
    creadas: _lineasResultado(json['creadas'], creadas: true),
    omitidas: _lineasResultado(json['omitidas'], creadas: false),
  );
}

/// Respuesta de `fn_registrar_oxigeno`
class ResultadoLecturasOxigenoSupabaseModel {
  const ResultadoLecturasOxigenoSupabaseModel(this.json);

  final Map<String, dynamic> json;

  ResultadoLecturasOxigeno toEntity() => ResultadoLecturasOxigeno(
    lecturas: _entero(json['lecturas']),
    umbral: json['umbral'] == null ? BotellaOxigenoEntity.umbralBajo : _entero(json['umbral']),
    creadas: _lineasResultado(json['creadas'], creadas: true),
    omitidas: _lineasResultado(json['omitidas'], creadas: false),
  );
}

/// Fila de `fn_estado_oxigeno` (y de `fn_estado_oxigeno_flota`, que añade el vehículo)
class BotellaOxigenoSupabaseModel {
  const BotellaOxigenoSupabaseModel(this.json);

  final Map<String, dynamic> json;

  BotellaOxigenoEntity toEntity() => BotellaOxigenoEntity(
    stockVehiculoId: json['stock_vehiculo_id']?.toString() ?? '',
    productoId: json['producto_id']?.toString() ?? '',
    productoNombre: _texto(json['producto_nombre']) ?? 'BOTELLA',
    posicion: _entero(json['posicion']),
    nivelPct: json['nivel_pct'] == null ? null : _entero(json['nivel_pct']),
    registradoAt: _instante(json['registrado_at']),
    registradoPorNombre: _texto(json['registrado_por_nombre']),
    vehiculoId: _texto(json['vehiculo_id']),
    matricula: _texto(json['matricula']),
    numeroInterno: _texto(json['numero_interno']),
    umbralBajoPct: json['umbral_bajo_pct'] == null ? BotellaOxigenoEntity.umbralBajo : _entero(json['umbral_bajo_pct']),
    umbralMedioPct:
        json['umbral_medio_pct'] == null ? BotellaOxigenoEntity.umbralMedio : _entero(json['umbral_medio_pct']),
  );
}

/// Fila de `productos` para el catálogo del pedido
class ProductoCatalogoSupabaseModel {
  const ProductoCatalogoSupabaseModel(this.json);

  final Map<String, dynamic> json;

  static const String select = 'id, nombre, nombre_comercial, categoria, unidad_medida';

  ProductoCatalogoEntity toEntity() => ProductoCatalogoEntity(
    id: json['id']?.toString() ?? '',
    nombre: (_texto(json['nombre']) ?? '').toUpperCase(),
    nombreComercial: _texto(json['nombre_comercial']),
    categoria: _texto(json['categoria']),
    unidadMedida: _texto(json['unidad_medida']),
  );
}
