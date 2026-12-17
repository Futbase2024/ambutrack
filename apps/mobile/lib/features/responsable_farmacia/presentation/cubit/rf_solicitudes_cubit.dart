import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/rf_almacen_repository.dart';
import '../../domain/repositories/rf_reposicion_repository.dart';
import '../utils/rf_grupo_solicitud.dart';
import 'rf_solicitudes_state.dart';

export 'rf_solicitudes_state.dart';

/// Bandeja de solicitudes de reposición: preparar (reserva) → entregar, o rechazar
class RfSolicitudesCubit extends Cubit<RfSolicitudesState> {
  RfSolicitudesCubit(this._repository, this._almacen) : super(const RfSolicitudesState());

  final RfReposicionRepository _repository;
  final RfAlmacenRepository _almacen;

  /// Entregadas que se muestran (las más recientes)
  static const int _maxEntregadas = 30;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _repository.getSolicitudes(),
        _almacen.getStock(),
      ]);
      final List<SolicitudReposicionEntity> todas = r[0] as List<SolicitudReposicionEntity>;
      final List<StockEntity> stock = r[1] as List<StockEntity>;
      emit(
        state.copyWith(
          cargando: false,
          solicitudes: <SolicitudReposicionEntity>[
            ...todas.where((SolicitudReposicionEntity s) => s.abierta),
            ...todas
                .where((SolicitudReposicionEntity s) => s.estado == EstadoSolicitudReposicion.servida)
                .take(_maxEntregadas),
          ],
          disponible: _disponible(stock),
          bajoMinimo: stock
              .where((StockEntity s) => s.activo && s.cantidadMinima > 0 && s.bajoCantidadMinima)
              .map((StockEntity s) => s.idProducto)
              .toSet(),
        ),
      );
    } catch (e) {
      debugPrint('❌ [RfSolicitudesCubit] $e');
      emit(state.copyWith(cargando: false, error: ErrorMapper.mensaje(e, accion: 'cargar las solicitudes')));
    }
  }

  static Map<String, int> _disponible(List<StockEntity> stock) {
    final Map<String, int> r = <String, int>{};
    for (final StockEntity s in stock.where((StockEntity s) => s.activo && !s.caducado)) {
      r[s.idProducto] = (r[s.idProducto] ?? 0) + s.cantidadDisponible.floor();
    }
    return r;
  }

  void cambiarPestana(RfPestanaSolicitudes p) => emit(state.copyWith(pestana: p));

  /// Lotes del almacén para un producto (FEFO primero)
  Future<List<LoteAlmacenEntity>> lotesAlmacen(String productoId) => _repository.getLotesAlmacen(productoId);

  /// Prepara cada línea (reserva lote y unidades). Devuelve null si fue bien o el mensaje de error
  Future<String?> preparar(List<RfPreparacionLinea> lineas) => _enSerie(
    lineas,
    (RfPreparacionLinea l) => _repository.preparar(
      solicitudId: l.solicitud.id,
      stockId: l.lote.stockId,
      cantidad: l.cantidad,
      motivoNoFefo: l.motivoNoFefo,
      retirarCaducado: l.retirarCaducado,
    ),
    'preparar la reposición',
  );

  /// Entrega lo preparado del grupo (mueve el stock reservado al vehículo)
  Future<String?> entregar(RfGrupoSolicitud grupo) => _enSerie(
    grupo.lineas.where((SolicitudReposicionEntity s) => s.preparada).toList(),
    (SolicitudReposicionEntity s) => _repository.entregar(s.id),
    'confirmar la entrega',
  );

  Future<String?> rechazar(RfGrupoSolicitud grupo, String motivo) => _enSerie(
    grupo.lineas.where((SolicitudReposicionEntity s) => s.abierta).toList(),
    (SolicitudReposicionEntity s) => _repository.rechazar(solicitudId: s.id, motivo: motivo),
    'rechazar la solicitud',
  );

  /// Servida sin movimiento de almacén, con la nota de cómo se atendió
  Future<String?> atenderSinAlmacen(RfGrupoSolicitud grupo, String nota) => _enSerie(
    grupo.lineas.where((SolicitudReposicionEntity s) => s.abierta).toList(),
    (SolicitudReposicionEntity s) => _repository.atenderSinAlmacen(solicitudId: s.id, nota: nota),
    'atender la solicitud',
  );

  /// Ejecuta la acción línea a línea; si una falla se detiene y lo indica (las anteriores ya quedaron hechas)
  Future<String?> _enSerie<T>(List<T> items, Future<void> Function(T item) accion, String descripcion) async {
    emit(state.copyWith(procesando: true));
    int hechas = 0;
    String? error;
    for (final T item in items) {
      try {
        await accion(item);
        hechas++;
      } catch (e) {
        debugPrint('❌ [RfSolicitudesCubit] $descripcion: $e');
        final String mensaje = ErrorMapper.mensaje(e, accion: descripcion);
        error = hechas == 0 ? mensaje : '$mensaje\n\nSe completaron $hechas de ${items.length} productos.';
        break;
      }
    }
    emit(state.copyWith(procesando: false));
    await cargar();
    return error;
  }
}
