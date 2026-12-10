import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/rf_almacen_repository.dart';
import '../../domain/repositories/rf_reposicion_repository.dart';
import '../utils/rf_linea_stock.dart';

class RfInicioState extends Equatable {
  const RfInicioState({
    this.carga = CargaJefatura.cargando,
    this.lineas = const <RfLineaStock>[],
    this.pendientes = const <SolicitudReposicionEntity>[],
    this.error,
  });

  final CargaJefatura carga;

  /// Stock del almacén con nombre de producto
  final List<RfLineaStock> lineas;

  /// Solicitudes de reposición sin atender (más antiguas primero)
  final List<SolicitudReposicionEntity> pendientes;
  final String? error;

  /// Lotes caducados o que caducan en ≤30 días (los que antes caducan primero)
  List<RfLineaStock> get caducidades {
    final List<RfLineaStock> r = lineas
        .where((RfLineaStock l) => l.diasCaducidad != null && l.diasCaducidad! <= 30 && l.stock.cantidadActual > 0)
        .toList();
    return r..sort((RfLineaStock a, RfLineaStock b) => a.diasCaducidad!.compareTo(b.diasCaducidad!));
  }

  /// Productos por debajo de su cantidad mínima
  List<RfLineaStock> get stockBajo => lineas.where((RfLineaStock l) => l.stockBajo).toList();

  @override
  List<Object?> get props => <Object?>[carga, lineas, pendientes, error];
}

/// Inicio del responsable de farmacia: solicitudes pendientes, caducidades y stock bajo
class RfInicioCubit extends Cubit<RfInicioState> {
  RfInicioCubit(this._almacen, this._reposicion) : super(const RfInicioState());

  final RfAlmacenRepository _almacen;
  final RfReposicionRepository _reposicion;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _almacen.getStock(),
        _almacen.getProductos(),
        _reposicion.getSolicitudes(estado: EstadoSolicitudReposicion.pendiente),
      ]);
      final List<SolicitudReposicionEntity> pendientes = List<SolicitudReposicionEntity>.of(
        r[2] as List<SolicitudReposicionEntity>,
      )..sort((SolicitudReposicionEntity a, SolicitudReposicionEntity b) => a.createdAt.compareTo(b.createdAt));
      emit(
        RfInicioState(
          carga: CargaJefatura.listo,
          lineas: lineasStock(r[0] as List<StockEntity>, r[1] as List<ProductoEntity>),
          pendientes: pendientes,
        ),
      );
    } catch (e) {
      debugPrint('❌ [RfInicioCubit] Error al cargar: $e');
      emit(
        RfInicioState(
          carga: CargaJefatura.error,
          lineas: state.lineas,
          pendientes: state.pendientes,
          error: 'No se ha podido cargar el almacén.',
        ),
      );
    }
  }
}
