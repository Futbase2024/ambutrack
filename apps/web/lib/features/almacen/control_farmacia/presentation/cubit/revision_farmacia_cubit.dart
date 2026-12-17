import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/linea_control_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/preparador_control_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/repositories/control_farmacia_repository.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/revision_farmacia_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Revisión de farmacia: importar la hoja en papel con IA o hacer el recuento a mano, y grabarla
class RevisionFarmaciaCubit extends Cubit<RevisionFarmaciaState> {
  RevisionFarmaciaCubit(this._repository) : super(const RevisionFarmaciaState());

  final ControlFarmaciaRepository _repository;
  final PreparadorControlFarmacia _preparador = const PreparadorControlFarmacia();
  List<EstadoControlFarmaciaEntity> _estado = const <EstadoControlFarmaciaEntity>[];

  /// Unidades en el almacén por producto (columna "Ahora")
  Map<String, int> _stock = const <String, int>{};

  static const int maxBytesPdf = 20 * 1024 * 1024;
  static const int maxBytesImagen = 5 * 1024 * 1024;

  Future<void> iniciar(OrigenRevisionFarmacia origen) async {
    emit(RevisionFarmaciaState(origen: origen));
    try {
      final List<Object> datos = await Future.wait<Object>(<Future<Object>>[
        _repository.getCatalogo(),
        _repository.getEstadoActual(),
        _repository.getStockActual(),
      ]);
      _estado = datos[1] as List<EstadoControlFarmaciaEntity>;
      _stock = datos[2] as Map<String, int>;
      emit(
        state.copyWith(
          operacion: OperacionRevisionFarmacia.ninguna,
          catalogo: datos[0] as List<ProductoFarmaciaEntity>,
          lineas: origen == OrigenRevisionFarmacia.manual ? _preparador.desdeEstado(_estado) : null,
        ),
      );
    } on Exception catch (e) {
      debugPrint('❌ RevisionFarmaciaCubit.iniciar: $e');
      emit(state.copyWith(operacion: OperacionRevisionFarmacia.ninguna, error: e.toString()));
    }
  }

  Future<void> leerDocumento(DocumentoControlFarmacia documento) async {
    if (state.ocupado) {
      return;
    }
    final bool esPdf = documento.mediaType == 'application/pdf';
    if (documento.bytes.length > (esPdf ? maxBytesPdf : maxBytesImagen)) {
      emit(state.copyWith(error: esPdf ? 'El PDF pasa de 20 MB.' : 'La imagen pasa de 5 MB: usa una captura.'));
      return;
    }
    emit(state.copyWith(operacion: OperacionRevisionFarmacia.leyendo, archivoNombre: documento.nombre));
    try {
      final LecturaControlFarmaciaEntity lectura = await _repository.leerDocumento(documento);
      if (lectura.filas.isEmpty) {
        final String avisos = lectura.avisos.isEmpty ? '' : '\n\n${lectura.avisos.join('\n')}';
        emit(
          state.copyWith(
            operacion: OperacionRevisionFarmacia.ninguna,
            error: 'No se encontró ningún medicamento en el documento.$avisos',
          ),
        );
        return;
      }
      final List<LineaControlFarmacia> lineas = _preparador.desdeLectura(lectura.filas, _stock, _nombres());
      debugPrint('✅ RevisionFarmaciaCubit: ${lineas.length} filas leídas');
      emit(
        state.copyWith(
          operacion: OperacionRevisionFarmacia.ninguna,
          lineas: lineas,
          avisosLectura: lectura.avisos,
          filtro: FiltroRevisionFarmacia.todas,
        ),
      );
    } on Exception catch (e) {
      debugPrint('❌ RevisionFarmaciaCubit.leerDocumento: $e');
      emit(state.copyWith(operacion: OperacionRevisionFarmacia.ninguna, error: e.toString()));
    }
  }

  void cambiarProducto(int indice, String? productoId) {
    final String? nombre = productoId == null ? null : _nombres()[productoId];
    if (nombre == null) {
      return;
    }
    final int actual = _stock[productoId] ?? 0;
    _actualizar(
      indice,
      (LineaControlFarmacia l) => LineaControlFarmacia(
        indice: l.indice,
        seccion: l.seccion,
        orden: l.orden,
        nombreHoja: l.nombreHoja,
        productoId: productoId,
        productoNombre: nombre,
        cantidad: l.cantidad,
        caducidades: l.caducidades,
        cantidadActual: actual,
        incluir: l.incluir,
      ),
    );
  }

  /// Da de alta en el catálogo el producto que no existía y lo asigna a la línea
  Future<void> crearProducto(int indice, {required String nombre, required String categoria}) async {
    if (state.ocupado) {
      return;
    }
    try {
      final ProductoFarmaciaEntity p = await _repository.crearProducto(nombre: nombre, categoria: categoria);
      debugPrint('✅ RevisionFarmaciaCubit: producto creado ${p.nombre}');
      final List<ProductoFarmaciaEntity> catalogo = <ProductoFarmaciaEntity>[...state.catalogo, p]
        ..sort((ProductoFarmaciaEntity a, ProductoFarmaciaEntity b) => a.nombre.compareTo(b.nombre));
      emit(state.copyWith(catalogo: catalogo));
      cambiarProducto(indice, p.id);
    } on Exception catch (e) {
      debugPrint('❌ RevisionFarmaciaCubit.crearProducto: $e');
      emit(state.copyWith(error: e.toString()));
    }
  }

  /// Da de alta en el catálogo (Medicación, con caducidad) todos los medicamentos de las líneas marcadas
  /// sin producto y se los asigna. Las filas con el mismo nombre comparten producto.
  Future<void> crearFaltantes() async {
    final List<String> nombres = state.sinProducto;
    if (nombres.isEmpty || state.ocupado) {
      return;
    }
    emit(state.copyWith(operacion: OperacionRevisionFarmacia.creandoProductos));
    final Map<String, ProductoFarmaciaEntity> creados = <String, ProductoFarmaciaEntity>{};
    String? error;
    for (final String nombre in nombres) {
      try {
        creados[nombre] = await _repository.crearProducto(nombre: nombre, categoria: 'MEDICACION');
      } on Exception catch (e) {
        debugPrint('❌ RevisionFarmaciaCubit.crearFaltantes: $nombre → $e');
        error = 'No se pudo crear $nombre: $e';
      }
    }
    debugPrint('✅ RevisionFarmaciaCubit: ${creados.length} productos creados');
    final List<ProductoFarmaciaEntity> catalogo = <ProductoFarmaciaEntity>[...state.catalogo, ...creados.values]
      ..sort((ProductoFarmaciaEntity a, ProductoFarmaciaEntity b) => a.nombre.compareTo(b.nombre));
    final List<LineaControlFarmacia> lineas = state.lineas.map((LineaControlFarmacia l) {
      final ProductoFarmaciaEntity? p = l.productoId == null ? creados[l.nombreHoja.trim().toUpperCase()] : null;
      return p == null || !l.incluir ? l : l.copyWith(productoId: p.id, productoNombre: p.nombre, cantidadActual: 0);
    }).toList();
    emit(
      state.copyWith(operacion: OperacionRevisionFarmacia.ninguna, catalogo: catalogo, lineas: lineas, error: error),
    );
  }

  void cambiarCantidad(int indice, int? cantidad) =>
      _actualizar(indice, (LineaControlFarmacia l) => l.copyWith(cantidad: cantidad, borrarCantidad: cantidad == null));

  void cambiarCaducidades(int indice, List<DateTime> fechas) =>
      _actualizar(indice, (LineaControlFarmacia l) => l.copyWith(caducidades: fechas));

  void marcarRevisada(int indice) => _actualizar(indice, (LineaControlFarmacia l) => l.copyWith(dudosa: false));

  void alternar(int indice) => _actualizar(indice, (LineaControlFarmacia l) => l.copyWith(incluir: !l.incluir));

  void cambiarFiltro(FiltroRevisionFarmacia filtro) => emit(state.copyWith(filtro: filtro));

  void buscar(String texto) => emit(state.copyWith(busqueda: texto));

  /// Añade al recuento un producto del catálogo que aún no está en la hoja
  void anadirProducto(String productoId, String seccion) {
    final String? nombre = _nombres()[productoId];
    if (nombre == null || state.lineas.any((LineaControlFarmacia l) => l.productoId == productoId)) {
      return;
    }
    final int maxOrden = state.lineas.fold<int>(0, (int m, LineaControlFarmacia l) => l.orden > m ? l.orden : m);
    final int indice = state.lineas.fold<int>(-1, (int m, LineaControlFarmacia l) => l.indice > m ? l.indice : m) + 1;
    final LineaControlFarmacia nueva = LineaControlFarmacia(
      indice: indice,
      seccion: seccion.trim().isEmpty ? 'OTROS' : seccion.trim().toUpperCase(),
      orden: maxOrden + PreparadorControlFarmacia.pasoOrden,
      nombreHoja: nombre.toUpperCase(),
      productoId: productoId,
      productoNombre: nombre,
    );
    emit(state.copyWith(lineas: <LineaControlFarmacia>[...state.lineas, nueva], filtro: FiltroRevisionFarmacia.todas));
  }

  Future<void> guardar({String? observaciones}) async {
    final List<LineaRevisionFarmaciaInput> lineas = _preparador.aGrabar(state.lineas);
    if (lineas.isEmpty || state.ocupado) {
      return;
    }
    emit(state.copyWith(operacion: OperacionRevisionFarmacia.guardando));
    try {
      final ResultadoRevisionFarmacia r = await _repository.registrarRevision(
        lineas: lineas,
        origen: state.origen,
        documentoNombre: state.archivoNombre,
        observaciones: observaciones,
      );
      debugPrint('✅ RevisionFarmaciaCubit: ${r.lineas} líneas, ${r.ajustes} ajustes, ${r.faltas} faltas');
      emit(state.copyWith(operacion: OperacionRevisionFarmacia.guardada, resultado: r));
    } on Exception catch (e) {
      debugPrint('❌ RevisionFarmaciaCubit.guardar: $e');
      emit(state.copyWith(operacion: OperacionRevisionFarmacia.ninguna, error: e.toString()));
    }
  }

  Map<String, String> _nombres() => <String, String>{
    for (final ProductoFarmaciaEntity p in state.catalogo) p.id: p.nombre,
  };

  void _actualizar(int indice, LineaControlFarmacia Function(LineaControlFarmacia) cambio) {
    emit(
      state.copyWith(lineas: state.lineas.map((LineaControlFarmacia l) => l.indice == indice ? cambio(l) : l).toList()),
    );
  }
}
