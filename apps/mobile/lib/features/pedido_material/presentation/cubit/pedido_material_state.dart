import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Producto de la dotación del vehículo (líneas del mismo producto sumadas)
class ProductoDotacion extends Equatable {
  const ProductoDotacion({
    required this.productoId,
    required this.nombre,
    required this.actual,
    required this.minima,
    this.categoria,
    this.caducado = false,
  });

  final String productoId;
  final String nombre;
  final String? categoria;
  final int actual;
  final int minima;
  final bool caducado;

  /// Unidades que faltan para llegar al mínimo (0 si está completo)
  int get faltan => minima > actual ? minima - actual : 0;

  /// Causa con la que se propone pedirlo
  CausaReposicion get causaSugerida => caducado ? CausaReposicion.caducidad : CausaReposicion.falta;

  @override
  List<Object?> get props => <Object?>[productoId, actual, minima, caducado];
}

/// Estado de la pantalla "Pedir material"
class PedidoMaterialState extends Equatable {
  const PedidoMaterialState({
    this.cargando = true,
    this.error,
    this.matricula,
    this.dotacion = const <ProductoDotacion>[],
    this.catalogo,
    this.cargandoCatalogo = false,
    this.errorCatalogo,
    this.busqueda = '',
    this.lineas = const <String, LineaPedidoReposicion>{},
    this.enviando = false,
  });

  final bool cargando;
  final String? error;
  final String? matricula;

  /// Faltas y caducados primero, luego por nombre
  final List<ProductoDotacion> dotacion;

  /// null hasta que se abre la pestaña Catálogo
  final List<ProductoCatalogoEntity>? catalogo;
  final bool cargandoCatalogo;
  final String? errorCatalogo;
  final String busqueda;

  /// Líneas del pedido por id de producto, en el orden en que se añadieron
  final Map<String, LineaPedidoReposicion> lineas;
  final bool enviando;

  int get totalLineas => lineas.length;

  int cantidadDe(String productoId) => lineas[productoId]?.cantidad ?? 0;

  bool _coincide(String texto) => busqueda.isEmpty || texto.toUpperCase().contains(busqueda.toUpperCase());

  List<ProductoDotacion> get dotacionFiltrada =>
      dotacion.where((ProductoDotacion p) => _coincide(p.nombre)).toList();

  List<ProductoCatalogoEntity> get catalogoFiltrado => (catalogo ?? const <ProductoCatalogoEntity>[])
      .where((ProductoCatalogoEntity p) => _coincide('${p.nombre} ${p.nombreComercial ?? ''}'))
      .toList();

  PedidoMaterialState copyWith({
    bool? cargando,
    String? error,
    String? matricula,
    List<ProductoDotacion>? dotacion,
    List<ProductoCatalogoEntity>? catalogo,
    bool? cargandoCatalogo,
    String? errorCatalogo,
    String? busqueda,
    Map<String, LineaPedidoReposicion>? lineas,
    bool? enviando,
  }) => PedidoMaterialState(
    cargando: cargando ?? this.cargando,
    error: error,
    matricula: matricula ?? this.matricula,
    dotacion: dotacion ?? this.dotacion,
    catalogo: catalogo ?? this.catalogo,
    cargandoCatalogo: cargandoCatalogo ?? this.cargandoCatalogo,
    errorCatalogo: errorCatalogo,
    busqueda: busqueda ?? this.busqueda,
    lineas: lineas ?? this.lineas,
    enviando: enviando ?? this.enviando,
  );

  @override
  List<Object?> get props => <Object?>[
    cargando,
    error,
    matricula,
    dotacion,
    catalogo,
    cargandoCatalogo,
    errorCatalogo,
    busqueda,
    lineas,
    enviando,
  ];
}
