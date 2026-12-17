import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/caducidad_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/linea_control_farmacia.dart';
import 'package:equatable/equatable.dart';

enum OperacionRevisionFarmacia { cargando, ninguna, leyendo, creandoProductos, guardando, guardada }

enum FiltroRevisionFarmacia {
  todas('Todas'),
  revisar('Por revisar'),
  faltas('A cero'),
  caducan('Caducan ≤ 3 meses'),
  cambios('Cambian');

  const FiltroRevisionFarmacia(this.etiqueta);

  final String etiqueta;
}

/// Estado del diálogo de revisión (importar la hoja o recuento manual)
class RevisionFarmaciaState extends Equatable {
  const RevisionFarmaciaState({
    this.origen = OrigenRevisionFarmacia.importacion,
    this.operacion = OperacionRevisionFarmacia.cargando,
    this.catalogo = const <ProductoFarmaciaEntity>[],
    this.lineas = const <LineaControlFarmacia>[],
    this.avisosLectura = const <String>[],
    this.archivoNombre,
    this.filtro = FiltroRevisionFarmacia.todas,
    this.busqueda = '',
    this.error,
    this.resultado,
  });

  final OrigenRevisionFarmacia origen;
  final OperacionRevisionFarmacia operacion;
  final List<ProductoFarmaciaEntity> catalogo;
  final List<LineaControlFarmacia> lineas;
  final List<String> avisosLectura;
  final String? archivoNombre;
  final FiltroRevisionFarmacia filtro;
  final String busqueda;
  final String? error;
  final ResultadoRevisionFarmacia? resultado;

  bool get ocupado =>
      operacion == OperacionRevisionFarmacia.cargando ||
      operacion == OperacionRevisionFarmacia.leyendo ||
      operacion == OperacionRevisionFarmacia.creandoProductos ||
      operacion == OperacionRevisionFarmacia.guardando;

  /// Nombres de la hoja (sin repetir) de las líneas marcadas que no tienen producto del catálogo
  List<String> get sinProducto => marcadas
      .where((LineaControlFarmacia l) => l.productoId == null)
      .map((LineaControlFarmacia l) => l.nombreHoja.trim().toUpperCase())
      .toSet()
      .toList();

  bool get esImportacion => origen == OrigenRevisionFarmacia.importacion;

  Iterable<LineaControlFarmacia> get marcadas => lineas.where((LineaControlFarmacia l) => l.incluir);

  int get marcadasValidas => marcadas.where((LineaControlFarmacia l) => l.valida).length;

  int get marcadasIncompletas => marcadas.where((LineaControlFarmacia l) => !l.valida).length;

  int get porRevisar => lineas.where((LineaControlFarmacia l) => l.estado != EstadoLineaControl.correcta).length;

  int get faltas => marcadas.where((LineaControlFarmacia l) => l.esFalta).length;

  List<LineaControlFarmacia> get visibles {
    final String q = busqueda.trim().toUpperCase();
    return lineas.where((LineaControlFarmacia l) {
      if (q.isNotEmpty &&
          !l.nombreHoja.toUpperCase().contains(q) &&
          !(l.productoNombre ?? '').toUpperCase().contains(q)) {
        return false;
      }
      return switch (filtro) {
        FiltroRevisionFarmacia.todas => true,
        FiltroRevisionFarmacia.revisar => l.estado != EstadoLineaControl.correcta,
        FiltroRevisionFarmacia.faltas => l.esFalta,
        FiltroRevisionFarmacia.caducan =>
          (l.cantidad ?? 0) > 0 &&
              (CaducidadFarmacia.peor(l.caducidades)?.index ?? 99) <= EstadoCaducidad.proxima.index,
        FiltroRevisionFarmacia.cambios => l.cambia,
      };
    }).toList();
  }

  RevisionFarmaciaState copyWith({
    OrigenRevisionFarmacia? origen,
    OperacionRevisionFarmacia? operacion,
    List<ProductoFarmaciaEntity>? catalogo,
    List<LineaControlFarmacia>? lineas,
    List<String>? avisosLectura,
    String? archivoNombre,
    FiltroRevisionFarmacia? filtro,
    String? busqueda,
    String? error,
    ResultadoRevisionFarmacia? resultado,
  }) {
    return RevisionFarmaciaState(
      origen: origen ?? this.origen,
      operacion: operacion ?? this.operacion,
      catalogo: catalogo ?? this.catalogo,
      lineas: lineas ?? this.lineas,
      avisosLectura: avisosLectura ?? this.avisosLectura,
      archivoNombre: archivoNombre ?? this.archivoNombre,
      filtro: filtro ?? this.filtro,
      busqueda: busqueda ?? this.busqueda,
      error: error,
      resultado: resultado ?? this.resultado,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    origen,
    operacion,
    catalogo,
    lineas,
    avisosLectura,
    archivoNombre,
    filtro,
    busqueda,
    error,
    resultado,
  ];
}
