import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart' hide MovimientoStockEntity, StockDataSource;
import 'package:ambutrack_web/features/almacen/domain/repositories/producto_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Estado de la asignación masiva de Códigos Nacionales desde CIMA
class AsignarCnState extends Equatable {
  const AsignarCnState({
    required this.pendientes,
    this.seleccionadoId,
    this.guardando = false,
    this.error,
    this.asignados = 0,
  });

  /// Medicamentos activos sin CN que quedan por revisar
  final List<ProductoEntity> pendientes;
  final String? seleccionadoId;
  final bool guardando;

  /// Último error al guardar (se limpia al volver a intentar)
  final String? error;

  /// CN asignados en esta sesión
  final int asignados;

  ProductoEntity? get seleccionado {
    for (final ProductoEntity p in pendientes) {
      if (p.id == seleccionadoId) {
        return p;
      }
    }
    return null;
  }

  AsignarCnState copyWith({
    List<ProductoEntity>? pendientes,
    String? seleccionadoId,
    bool? guardando,
    String? error,
    int? asignados,
  }) {
    return AsignarCnState(
      pendientes: pendientes ?? this.pendientes,
      seleccionadoId: seleccionadoId ?? this.seleccionadoId,
      guardando: guardando ?? this.guardando,
      error: error,
      asignados: asignados ?? this.asignados,
    );
  }

  @override
  List<Object?> get props => <Object?>[pendientes, seleccionadoId, guardando, error, asignados];
}

/// Recorre los medicamentos sin CN y guarda el CN de la presentación de CIMA elegida.
///
/// Se registra a mano en `initializeDependencies()` (sin build_runner).
class AsignarCnCubit extends Cubit<AsignarCnState> {
  AsignarCnCubit(this._repository) : super(const AsignarCnState(pendientes: <ProductoEntity>[]));

  final ProductoRepository _repository;

  /// Carga la lista de trabajo: medicamentos activos sin CN, por nombre
  void iniciar(List<ProductoEntity> productos) {
    final List<ProductoEntity> pendientes = productos
        .where((ProductoEntity p) => p.activo && p.esMedicacion && (p.codigoNacional ?? '').isEmpty)
        .toList()
      ..sort((ProductoEntity a, ProductoEntity b) => a.nombre.compareTo(b.nombre));
    emit(AsignarCnState(pendientes: pendientes, seleccionadoId: pendientes.isEmpty ? null : pendientes.first.id));
  }

  void seleccionar(String id) => emit(state.copyWith(seleccionadoId: id));

  /// Pasa al siguiente sin asignar nada (el producto sigue pendiente)
  void omitir() {
    final List<ProductoEntity> p = state.pendientes;
    final int i = p.indexWhere((ProductoEntity x) => x.id == state.seleccionadoId);
    if (i >= 0 && p.length > 1) {
      emit(state.copyWith(seleccionadoId: p[(i + 1) % p.length].id));
    }
  }

  /// Guarda el CN de [presentacion] en el producto seleccionado y pasa al siguiente
  Future<void> asignar(PresentacionCimaEntity presentacion) async {
    final ProductoEntity? producto = state.seleccionado;
    final String? cn = presentacion.codigoNacional;
    if (producto == null || cn == null || state.guardando) {
      return;
    }
    emit(state.copyWith(guardando: true));
    try {
      await _repository.update(producto.copyWith(codigoNacional: cn));
      debugPrint('💊 AsignarCn: ${producto.nombre} → CN $cn');
      final List<ProductoEntity> p = List<ProductoEntity>.of(state.pendientes);
      final int i = p.indexWhere((ProductoEntity x) => x.id == producto.id);
      p.removeAt(i);
      emit(AsignarCnState(
        pendientes: p,
        seleccionadoId: p.isEmpty ? null : p[i.clamp(0, p.length - 1)].id,
        asignados: state.asignados + 1,
      ));
    } catch (e) {
      debugPrint('❌ AsignarCn: $e');
      final String msg = e.toString().contains('uq_productos_codigo_nacional')
          ? 'Ese Código Nacional ya está asignado a otro producto del catálogo. '
              'Puede que este producto esté duplicado.'
          : 'No se pudo guardar el Código Nacional: $e';
      emit(state.copyWith(guardando: false, error: msg));
    }
  }
}

/// Término de búsqueda en CIMA a partir del nombre del catálogo:
/// la primera palabra significativa, sin tildes (ej. "SUERO FISIOLÓGICO 250ML" → "FISIOLOGICO")
String terminoCimaDesdeNombre(String nombre) {
  const Set<String> genericas = <String>{
    'SUERO', 'GEL', 'ACIDO', 'CREMA', 'SOLUCION', 'BROMURO', 'CLORURO', 'SULFATO', 'AGUA', 'CUTANEO', 'APOSITO',
  };
  final List<String> palabras = sinTildes(nombre.toUpperCase())
      .split(RegExp('[^A-Z]+'))
      .where((String w) => w.length >= 4)
      .toList();
  if (palabras.isEmpty) {
    return nombre.trim();
  }
  return palabras.firstWhere((String w) => !genericas.contains(w), orElse: () => palabras.first);
}

/// Números de un nombre (dosis, volumen, unidades), con coma decimal normalizada
Set<String> numerosDe(String texto) =>
    RegExp(r'\d+(?:\.\d+)?').allMatches(texto.replaceAll(',', '.')).map((RegExpMatch m) => m[0]!).toSet();

String sinTildes(String s) {
  const String con = 'ÁÉÍÓÚÜÑáéíóúüñ';
  const String sin = 'AEIOUUNaeiouun';
  final StringBuffer b = StringBuffer();
  for (final int c in s.runes) {
    final int i = con.indexOf(String.fromCharCode(c));
    b.write(i >= 0 ? sin[i] : String.fromCharCode(c));
  }
  return b.toString();
}
