import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/rf_almacen_repository.dart';
import '../../domain/repositories/rf_flota_repository.dart';
import '../../domain/repositories/rf_reposicion_repository.dart';
import '../utils/rf_linea_stock.dart';
import 'rf_almacen_state.dart';

export 'rf_almacen_state.dart';

/// Stock del almacén por lote: entradas, transferencias a vehículo y bajas
class RfAlmacenCubit extends Cubit<RfAlmacenState> {
  RfAlmacenCubit(this._almacen, this._flota, this._reposicion) : super(const RfAlmacenState());

  final RfAlmacenRepository _almacen;
  final RfFlotaRepository _flota;
  final RfReposicionRepository _reposicion;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _almacen.getStock(),
        _almacen.getProductos(),
        _flota.getVehiculos(),
      ]);
      final List<ProductoEntity> productos = r[1] as List<ProductoEntity>;
      emit(
        state.copyWith(
          carga: CargaJefatura.listo,
          lineas: lineasStock(r[0] as List<StockEntity>, productos),
          productos: productos.where((ProductoEntity p) => p.activo).toList()
            ..sort((ProductoEntity a, ProductoEntity b) => a.nombre.compareTo(b.nombre)),
          vehiculos: (r[2] as List<VehiculoEntity>)
              .where((VehiculoEntity v) => v.estado != VehiculoEstado.baja)
              .toList(),
        ),
      );
      await _cargarMovimientos();
    } catch (e) {
      debugPrint('❌ [RfAlmacenCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar el almacén.'));
    }
  }

  /// El registro es informativo: si falla, el stock sigue siendo usable
  Future<void> _cargarMovimientos() async {
    try {
      emit(state.copyWith(movimientos: await _almacen.getMovimientos()));
    } catch (e) {
      debugPrint('⚠️ [RfAlmacenCubit] Movimientos no disponibles: $e');
    }
  }

  void filtrar(RfFiltroAlmacen filtro) => emit(state.copyWith(filtro: filtro));

  void buscar(String texto) => emit(state.copyWith(busqueda: texto));

  /// Transfiere [cantidad] del lote al vehículo. Devuelve null si va bien o el mensaje de error.
  Future<String?> transferir({
    required RfLineaStock linea,
    required VehiculoEntity vehiculo,
    required int cantidad,
    String? motivoNoFefo,
  }) => _operacion(
    () => _reposicion.transferir(
      stockId: linea.stock.id,
      vehiculoId: vehiculo.id,
      cantidad: cantidad,
      motivoNoFefo: motivoNoFefo,
    ),
    'transferir el material',
  );

  /// Entrada de material al almacén (lote y caducidad opcionales)
  Future<String?> registrarEntrada(LineaRecepcionCompra linea) =>
      _operacion(() => _almacen.registrarEntrada(linea), 'registrar la entrada');

  /// Baja de las unidades libres del lote (caducado o roto)
  Future<String?> darDeBaja(RfLineaStock linea, {String? motivo}) =>
      _operacion(() => _almacen.darDeBaja(stockId: linea.stock.id, motivo: motivo), 'dar de baja el lote');

  Future<String?> _operacion(Future<Object?> Function() accion, String descripcion) async {
    emit(state.copyWith(procesando: true));
    try {
      await accion();
      emit(state.copyWith(procesando: false));
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ [RfAlmacenCubit] Error al $descripcion: $e');
      emit(state.copyWith(procesando: false));
      return ErrorMapper.mensaje(e, accion: descripcion);
    }
  }
}
