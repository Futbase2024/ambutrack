import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_state.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/vehiculo_repository.dart';
import 'package:ambutrack_web/features/vehiculos/equipamiento/domain/repositories/equipamiento_vehiculo_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lógica del asistente que saca material sanitario de un vehículo hacia otro vehículo o al almacén.
///
/// Se registra a mano en `initializeDependencies()` (sin build_runner).
class MoverVehiculoCubit extends Cubit<MoverVehiculoState> {
  MoverVehiculoCubit(this._reposicion, this._vehiculos, this._equipamiento) : super(const MoverVehiculoState());

  final ReposicionRepository _reposicion;
  final VehiculoRepository _vehiculos;
  final EquipamientoVehiculoRepository _equipamiento;

  String _mensaje(Object e) => e.toString().replaceFirst('Exception: ', '');

  /// Vehículos activos y almacenes de destino
  Future<void> cargarInicial() async {
    emit(state.copyWith(cargando: true, limpiarError: true));
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _vehiculos.getAll(orderBy: 'matricula'),
        _reposicion.getAlmacenesDestino(),
      ]);
      final List<VehiculoEntity> activos = (r[0] as List<VehiculoEntity>)
          .where((VehiculoEntity v) => v.estado == VehiculoEstado.activo)
          .toList();
      emit(state.copyWith(cargando: false, vehiculos: activos, almacenes: r[1] as List<AlmacenEntity>));
    } catch (e) {
      debugPrint('❌ MoverVehiculoCubit: carga inicial: $e');
      emit(state.copyWith(cargando: false, error: _mensaje(e)));
    }
  }

  /// Lotes con unidades del vehículo de origen, por producto y caducidad
  Future<void> cargarLotes(String vehiculoId) async {
    emit(state.copyWith(cargando: true, limpiarError: true, lotes: const <LoteMovible>[]));
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _equipamiento.getDotacion(vehiculoId),
        _reposicion.getLotesVehiculo(vehiculoId),
      ]);
      final Map<String, StockVehiculoEntity> lineas = <String, StockVehiculoEntity>{
        for (final StockVehiculoEntity l in r[0] as List<StockVehiculoEntity>) l.id: l,
      };
      final List<LoteMovible> lotes = <LoteMovible>[
        for (final LoteVehiculoEntity lote in r[1] as List<LoteVehiculoEntity>)
          if (lineas[lote.stockVehiculoId] != null) LoteMovible(lote: lote, linea: lineas[lote.stockVehiculoId]!),
      ]..sort((LoteMovible a, LoteMovible b) => a.productoNombre.compareTo(b.productoNombre));
      emit(state.copyWith(cargando: false, lotes: lotes));
    } catch (e) {
      debugPrint('❌ MoverVehiculoCubit: lotes: $e');
      emit(state.copyWith(cargando: false, error: _mensaje(e)));
    }
  }

  /// Cambia las unidades de un lote (entre 0 y lo que hay en el vehículo)
  void editarCantidad(int index, int cantidad) {
    final List<LoteMovible> lotes = List<LoteMovible>.of(state.lotes);
    final LoteMovible l = lotes[index];
    final int nueva = cantidad.clamp(0, l.lote.cantidad);
    lotes[index] = l.copyWith(cantidad: nueva, incluido: nueva > 0);
    emit(state.copyWith(lotes: lotes));
  }

  /// Incluye/excluye un lote; al incluirlo propone todas sus unidades
  void alternar(int index) {
    final List<LoteMovible> lotes = List<LoteMovible>.of(state.lotes);
    lotes[index] = _conInclusion(lotes[index], incluir: !lotes[index].incluido);
    emit(state.copyWith(lotes: lotes));
  }

  void marcarTodos({required bool incluir}) {
    emit(state.copyWith(lotes: state.lotes.map((LoteMovible l) => _conInclusion(l, incluir: incluir)).toList()));
  }

  LoteMovible _conInclusion(LoteMovible l, {required bool incluir}) {
    if (!incluir || l.caducado) {
      return l.copyWith(incluido: false);
    }
    return l.copyWith(incluido: true, cantidad: l.cantidad > 0 ? l.cantidad : l.lote.cantidad);
  }

  /// Mueve los lotes seleccionados uno a uno; si uno falla se sigue con el resto
  Future<void> ejecutar({
    required DestinoMovimiento destino,
    required String motivo,
    String? vehiculoDestinoId,
    String? almacenId,
  }) async {
    final List<LoteMovible> items = state.seleccionados;
    emit(state.copyWith(ejecutando: true, progreso: 0, limpiarError: true));
    final List<MovimientoLoteResultado> resultados = <MovimientoLoteResultado>[];
    for (final LoteMovible item in items) {
      try {
        if (destino == DestinoMovimiento.vehiculo) {
          await _reposicion.transferirEntreVehiculos(
            loteId: item.lote.id,
            vehiculoDestinoId: vehiculoDestinoId!,
            cantidad: item.cantidad,
            motivo: motivo,
          );
        } else {
          await _reposicion.devolverAAlmacen(
            loteId: item.lote.id,
            almacenId: almacenId!,
            cantidad: item.cantidad,
            motivo: motivo,
          );
        }
        resultados.add(MovimientoLoteResultado(item: item));
      } catch (e) {
        debugPrint('❌ MoverVehiculoCubit: ${item.productoNombre}: $e');
        resultados.add(MovimientoLoteResultado(item: item, error: _mensaje(e)));
      }
      emit(state.copyWith(progreso: resultados.length));
    }
    emit(state.copyWith(ejecutando: false, resultados: resultados));
  }
}
