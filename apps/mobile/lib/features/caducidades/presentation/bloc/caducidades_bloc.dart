import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/caducidades_repository.dart';
import 'caducidades_event.dart';
import 'caducidades_state.dart';

part 'caducidades_bloc_acciones.dart';
part 'caducidades_bloc_helpers.dart';

/// BLoC para gestión de caducidades de equipamiento médico
///
/// Maneja la visualización, filtrado y acciones sobre items con caducidad.
/// Las acciones de escritura (reposición, incidencia, edición, borrado)
/// viven en [_CaducidadesAccionesMixin] (`caducidades_bloc_acciones.dart`).
@injectable
class CaducidadesBloc extends Bloc<CaducidadesEvent, CaducidadesState> with _CaducidadesAccionesMixin {
  CaducidadesBloc({
    required CaducidadesRepository repository,
  })  : _repository = repository,
        super(const CaducidadesState.initial()) {
    on<CaducidadesEvent>(_onEvent);
  }

  @override
  final CaducidadesRepository _repository;
  StreamSubscription<void>? _cambiosSub;
  String? _vehiculoEscuchado;

  /// Se suscribe a Realtime del vehículo (una sola vez por vehículo).
  /// Cada cambio remoto dispara un refresco silencioso.
  void _escucharCambios(String vehiculoId) {
    if (_vehiculoEscuchado == vehiculoId) {
      return;
    }
    _cambiosSub?.cancel();
    _vehiculoEscuchado = vehiculoId;
    _cambiosSub = _repository.watchCambios(vehiculoId).listen((_) {
      debugPrint('🔄 CaducidadesBloc: cambio remoto, refrescando');
      add(const CaducidadesEvent.refrescar());
    });
  }

  @override
  Future<void> close() async {
    await _cambiosSub?.cancel();
    return super.close();
  }

  /// Manejador principal de eventos
  Future<void> _onEvent(
    CaducidadesEvent event,
    Emitter<CaducidadesState> emit,
  ) async {
    await event.when(
      started: (vehiculoId) => _onStarted(emit, vehiculoId),
      cargarCaducidades: (vehiculoId) => _onCargarCaducidades(emit, vehiculoId),
      filtrarPorEstado: (filtro) => _onFiltrarPorEstado(emit, filtro),
      cargarAlertas: (vehiculoId) => _onCargarAlertas(emit, vehiculoId),
      solicitarReposicion: (vehiculoId, productoId, nombre, cantidad, motivo, usuarioId) =>
          _onSolicitarReposicion(emit, vehiculoId, productoId, nombre, cantidad, motivo, usuarioId),
      registrarIncidencia: (vehiculoId, titulo, descripcion, reportadoPor, reportadoPorNombre, empresaId) =>
          _onRegistrarIncidencia(emit, vehiculoId, titulo, descripcion, reportadoPor, reportadoPorNombre, empresaId),
      resolverAlerta: (alertaId, usuarioId) => _onResolverAlerta(emit, alertaId, usuarioId),
      actualizarItem: (itemId, cantidad, fecha, lote, ubicacion, obs) => _onActualizarItem(
        emit,
        _CambiosItem(
          itemId: itemId,
          cantidadActual: cantidad,
          fechaCaducidad: fecha,
          lote: lote,
          ubicacion: ubicacion,
          observaciones: obs,
        ),
      ),
      eliminarItem: (itemId, vehiculoId, productoNombre, usuarioId) =>
          _onEliminarItem(emit, itemId, vehiculoId, productoNombre, usuarioId),
      refrescar: () => _onRefrescar(emit),
    );
  }

  // ===== Eventos de carga =====

  Future<void> _onStarted(
    Emitter<CaducidadesState> emit,
    String vehiculoId,
  ) async {
    debugPrint('📋 CaducidadesBloc: Iniciado para vehículo $vehiculoId');
    await _cargarDatos(emit, vehiculoId, null);
  }

  Future<void> _onCargarCaducidades(
    Emitter<CaducidadesState> emit,
    String vehiculoId,
  ) async {
    debugPrint('📋 CaducidadesBloc: Cargando caducidades...');
    emit(const CaducidadesState.loading());
    await _cargarDatos(emit, vehiculoId, null);
  }

  Future<void> _onFiltrarPorEstado(
    Emitter<CaducidadesState> emit,
    String? filtro,
  ) async {
    final _DatosCargados? datos = _datosCargados(state);
    if (datos == null) {
      return;
    }
    debugPrint('📋 CaducidadesBloc: Aplicando filtro: ${filtro ?? 'todas'}');
    await _cargarDatos(emit, datos.vehiculoId, filtro);
  }

  Future<void> _onCargarAlertas(
    Emitter<CaducidadesState> emit,
    String vehiculoId,
  ) async {
    debugPrint('⚠️ CaducidadesBloc: Cargando alertas...');
    // Las alertas se cargan automáticamente en _cargarDatos
    await _cargarDatos(emit, vehiculoId, null);
  }

  Future<void> _onRefrescar(Emitter<CaducidadesState> emit) async {
    final _DatosCargados? datos = _datosCargados(state);
    if (datos == null) {
      return;
    }
    debugPrint('🔄 CaducidadesBloc: Refrescando datos...');
    await _cargarDatos(emit, datos.vehiculoId, datos.filtroActual, isRefreshing: true);
  }

  // ===== Método auxiliar para cargar datos =====

  @override
  Future<void> _cargarDatos(
    Emitter<CaducidadesState> emit,
    String vehiculoId,
    String? filtro, {
    bool isRefreshing = false,
  }) async {
    _escucharCambios(vehiculoId);
    try {
      if (!isRefreshing) {
        emit(const CaducidadesState.loading());
      }

      // Cargar stock con caducidades
      final List<StockVehiculoEntity> items = await _repository.getStockConCaducidades(
        vehiculoId: vehiculoId,
        estadoCaducidad: filtro,
      );

      // Cargar alertas activas
      final List<AlertaStockEntity> alertas = await _repository.getAlertasCaducidad(
        vehiculoId: vehiculoId,
      );

      final _EstadisticasCaducidad stats = _EstadisticasCaducidad.desde(items);
      _logDatosCargados(items, stats, alertas.length);

      emit(
        CaducidadesState.loaded(
          items: items,
          alertas: alertas,
          vehiculoId: vehiculoId,
          filtroActual: filtro,
          totalItems: stats.total,
          itemsOk: stats.ok,
          itemsProximos: stats.proximos,
          itemsCriticos: stats.criticos,
          itemsCaducados: stats.caducados,
          isRefreshing: false,
        ),
      );
    } catch (e) {
      debugPrint('❌ CaducidadesBloc: Error al cargar datos - $e');
      emit(
        CaducidadesState.error(
          mensaje: ErrorMapper.mensaje(e, accion: 'cargar las caducidades'),
          vehiculoId: vehiculoId,
        ),
      );
    }
  }
}
