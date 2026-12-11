import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/stock_repository.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_planificador.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_vehiculo_state.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/vehiculo_repository.dart';
import 'package:ambutrack_web/features/vehiculos/equipamiento/domain/repositories/equipamiento_vehiculo_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lógica de los asistentes de transferencia de material sanitario a vehículos.
///
/// Se registra a mano en `initializeDependencies()` (sin build_runner).
class TransferenciaVehiculoCubit extends Cubit<TransferenciaVehiculoState> {
  TransferenciaVehiculoCubit(this._stock, this._vehiculos, this._equipamiento)
      : super(const TransferenciaVehiculoState());

  final StockRepository _stock;
  final VehiculoRepository _vehiculos;
  final EquipamientoVehiculoRepository _equipamiento;

  Future<List<VehiculoEntity>> _vehiculosActivos() async {
    final List<VehiculoEntity> todos = await _vehiculos.getAll(orderBy: 'matricula');
    return todos.where((VehiculoEntity v) => v.estado == VehiculoEstado.activo).toList();
  }

  String _mensaje(Object e) => e.toString().replaceFirst('Exception: ', '');

  /// Vehículos activos (paso de elección de vehículo en la reposición completa)
  Future<void> cargarVehiculos() async {
    emit(state.copyWith(cargando: true, limpiarError: true));
    try {
      emit(state.copyWith(cargando: false, vehiculos: await _vehiculosActivos()));
    } catch (e) {
      debugPrint('❌ TransferenciaVehiculoCubit: vehículos: $e');
      emit(state.copyWith(cargando: false, error: _mensaje(e)));
    }
  }

  /// Situación de todos los vehículos activos respecto a [productoId]
  Future<void> cargarDestinos(String productoId) async {
    emit(state.copyWith(cargando: true, limpiarError: true));
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _vehiculosActivos(),
        _equipamiento.getLineasPorProducto(productoId),
      ]);
      final List<VehiculoEntity> vehiculos = r[0] as List<VehiculoEntity>;
      final List<StockVehiculoEntity> lineas = r[1] as List<StockVehiculoEntity>;
      emit(state.copyWith(
        cargando: false,
        vehiculos: vehiculos,
        destinos: TransferenciaPlanificador.destinos(vehiculos, lineas),
      ));
    } catch (e) {
      debugPrint('❌ TransferenciaVehiculoCubit: destinos: $e');
      emit(state.copyWith(cargando: false, error: _mensaje(e)));
    }
  }

  /// Dotación del vehículo con la propuesta de reposición FEFO desde [stocks] del almacén
  Future<void> cargarReposicion(String vehiculoId, List<StockEntity> stocks) async {
    emit(state.copyWith(cargando: true, limpiarError: true, lineas: const <LineaReposicion>[]));
    try {
      final List<StockVehiculoEntity> dotacion = await _equipamiento.getDotacion(vehiculoId);
      emit(state.copyWith(cargando: false, lineas: TransferenciaPlanificador.lineasAReponer(dotacion, stocks)));
    } catch (e) {
      debugPrint('❌ TransferenciaVehiculoCubit: dotación: $e');
      emit(state.copyWith(cargando: false, error: _mensaje(e)));
    }
  }

  /// Cambia la cantidad o la inclusión de una línea de la reposición
  void editarLinea(int index, {int? cantidad, bool? incluida}) {
    final List<LineaReposicion> lineas = List<LineaReposicion>.of(state.lineas);
    final LineaReposicion l = lineas[index];
    final int nueva = (cantidad ?? l.cantidad).clamp(0, l.disponibleAlmacen);
    lineas[index] = l.copyWith(cantidad: nueva, incluida: (incluida ?? (cantidad != null || l.incluida)) && nueva > 0);
    emit(state.copyWith(lineas: lineas));
  }

  /// Incluye/excluye una línea; al incluirla sin cantidad propone lo que falta
  void alternarLinea(int index) {
    final List<LineaReposicion> lineas = List<LineaReposicion>.of(state.lineas);
    lineas[index] = _conInclusion(lineas[index], incluir: !lineas[index].incluida);
    emit(state.copyWith(lineas: lineas));
  }

  /// Marca o desmarca todas las líneas que tienen stock en el almacén
  void marcarTodas({required bool incluir}) {
    emit(state.copyWith(
      lineas: state.lineas.map((LineaReposicion l) => _conInclusion(l, incluir: incluir)).toList(),
    ));
  }

  LineaReposicion _conInclusion(LineaReposicion l, {required bool incluir}) {
    if (!incluir || l.sinStockAlmacen) {
      return l.copyWith(incluida: false);
    }
    final int cantidad = l.cantidad > 0 ? l.cantidad : l.faltan.clamp(1, l.disponibleAlmacen);
    return l.copyWith(incluida: true, cantidad: cantidad);
  }

  /// Ejecuta las transferencias en orden y guarda el resultado de cada una.
  ///
  /// Si una falla se sigue con las demás: el resultado final indica cuáles no se hicieron.
  Future<void> ejecutar({
    required List<TransferenciaItem> items,
    required String vehiculoId,
    required String motivo,
    String? motivoNoFefo,
  }) async {
    emit(state.copyWith(ejecutando: true, progreso: 0, limpiarError: true));
    final List<TransferenciaResultado> resultados = <TransferenciaResultado>[];
    for (final TransferenciaItem item in items) {
      try {
        await _stock.transferirAVehiculo(
          idStock: item.lote.id,
          vehiculoId: vehiculoId,
          cantidad: item.cantidad,
          motivo: motivo,
          motivoNoFefo: motivoNoFefo,
        );
        resultados.add(TransferenciaResultado(item: item));
      } catch (e) {
        debugPrint('❌ TransferenciaVehiculoCubit: ${item.productoNombre}: $e');
        resultados.add(TransferenciaResultado(item: item, error: _mensaje(e)));
      }
      emit(state.copyWith(progreso: resultados.length));
    }
    emit(state.copyWith(ejecutando: false, resultados: resultados));
  }
}
