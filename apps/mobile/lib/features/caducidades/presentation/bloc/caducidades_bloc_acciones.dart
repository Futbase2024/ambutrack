part of 'caducidades_bloc.dart';

/// Acciones de escritura del [CaducidadesBloc]
///
/// Reposición, incidencia, resolución de alertas, edición y borrado de items.
mixin _CaducidadesAccionesMixin on Bloc<CaducidadesEvent, CaducidadesState> {
  CaducidadesRepository get _repository;

  Future<void> _cargarDatos(
    Emitter<CaducidadesState> emit,
    String vehiculoId,
    String? filtro,
  );

  /// Error cuando el item a modificar ya no está en la lista cargada
  void _emitirItemNoDisponible(Emitter<CaducidadesState> emit, String vehiculoId) {
    debugPrint('❌ CaducidadesBloc: Item o vehículoId no disponible');
    emit(CaducidadesState.error(mensaje: 'No se pudo obtener la información del item', vehiculoId: vehiculoId));
  }

  Future<void> _onSolicitarReposicion(
    Emitter<CaducidadesState> emit,
    String vehiculoId,
    String productoId,
    String productoNombre,
    int cantidad,
    String motivo,
    String usuarioId,
  ) async {
    debugPrint('📝 CaducidadesBloc: Solicitando reposición de $productoNombre...');
    emit(CaducidadesState.procesando(mensaje: 'Solicitando reposición de $productoNombre...'));

    try {
      await _repository.solicitarReposicion(
        vehiculoId: vehiculoId,
        productoId: productoId,
        cantidadSolicitada: cantidad,
        motivo: motivo,
        usuarioId: usuarioId,
      );

      debugPrint('✅ CaducidadesBloc: Reposición solicitada exitosamente');
      emit(
        CaducidadesState.accionExitosa(
          mensaje: 'Solicitud de reposición registrada correctamente',
          vehiculoId: vehiculoId,
        ),
      );
    } catch (e) {
      debugPrint('❌ CaducidadesBloc: Error al solicitar reposición - $e');
      emit(
        CaducidadesState.error(
          mensaje: ErrorMapper.mensaje(e, accion: 'solicitar la reposición'),
          vehiculoId: vehiculoId,
        ),
      );
    }
  }

  Future<void> _onRegistrarIncidencia(
    Emitter<CaducidadesState> emit,
    String vehiculoId,
    String titulo,
    String descripcion,
    String reportadoPor,
    String reportadoPorNombre,
    String empresaId,
  ) async {
    debugPrint('🚨 CaducidadesBloc: Registrando incidencia...');
    emit(const CaducidadesState.procesando(mensaje: 'Registrando incidencia...'));

    try {
      await _repository.registrarIncidencia(
        vehiculoId: vehiculoId,
        titulo: titulo,
        descripcion: descripcion,
        reportadoPor: reportadoPor,
        reportadoPorNombre: reportadoPorNombre,
        empresaId: empresaId,
      );

      debugPrint('✅ CaducidadesBloc: Incidencia registrada exitosamente');
      emit(
        CaducidadesState.accionExitosa(
          mensaje: 'Incidencia registrada correctamente',
          vehiculoId: vehiculoId,
        ),
      );
    } catch (e) {
      debugPrint('❌ CaducidadesBloc: Error al registrar incidencia - $e');
      emit(
        CaducidadesState.error(
          mensaje: ErrorMapper.mensaje(e, accion: 'registrar la incidencia'),
          vehiculoId: vehiculoId,
        ),
      );
    }
  }

  Future<void> _onResolverAlerta(
    Emitter<CaducidadesState> emit,
    String alertaId,
    String usuarioId,
  ) async {
    debugPrint('✅ CaducidadesBloc: Resolviendo alerta $alertaId...');

    try {
      await _repository.resolverAlerta(alertaId: alertaId, usuarioId: usuarioId);

      // Recargar datos después de resolver
      final _DatosCargados? datos = _datosCargados(state);
      if (datos != null) {
        await _cargarDatos(emit, datos.vehiculoId, datos.filtroActual);
      }
    } catch (e) {
      debugPrint('❌ CaducidadesBloc: Error al resolver alerta - $e');
    }
  }

  Future<void> _onActualizarItem(
    Emitter<CaducidadesState> emit,
    _CambiosItem cambios,
  ) async {
    debugPrint('📝 CaducidadesBloc: Actualizando item ${cambios.itemId}...');

    try {
      // Capturar datos ANTES de cambiar el estado
      final _DatosCargados? datos = _datosCargados(state);
      final StockVehiculoEntity? currentItem = datos?.buscarItem(cambios.itemId);

      if (currentItem == null || datos == null) {
        return _emitirItemNoDisponible(emit, datos?.vehiculoId ?? '');
      }

      // Ahora sí, emitir estado de procesando
      emit(const CaducidadesState.procesando(mensaje: 'Actualizando item...'));

      await _repository.actualizarItem(stock: cambios.aplicarA(currentItem));

      debugPrint('✅ CaducidadesBloc: Item actualizado exitosamente');
      emit(CaducidadesState.accionExitosa(mensaje: 'Item actualizado correctamente', vehiculoId: datos.vehiculoId));
    } catch (e) {
      debugPrint('❌ CaducidadesBloc: Error al actualizar item - $e');
      emit(
        CaducidadesState.error(
          mensaje: ErrorMapper.mensaje(e, accion: 'actualizar el item'),
          // Intentar obtener vehiculoId del estado actual
          vehiculoId: _datosCargados(state)?.vehiculoId ?? '',
        ),
      );
    }
  }

  Future<void> _onEliminarItem(
    Emitter<CaducidadesState> emit,
    String itemId,
    String vehiculoId,
    String productoNombre,
    String usuarioId,
  ) async {
    debugPrint('🗑️ CaducidadesBloc: Eliminando item $productoNombre...');

    try {
      // Capturar productoId ANTES de cambiar el estado
      final StockVehiculoEntity? currentItem = _datosCargados(state)?.buscarItem(itemId);

      if (currentItem == null) {
        return _emitirItemNoDisponible(emit, vehiculoId);
      }

      // Ahora sí, emitir estado de procesando
      emit(CaducidadesState.procesando(mensaje: 'Eliminando $productoNombre...'));

      await _repository.eliminarItem(
        vehiculoId: vehiculoId,
        productoId: currentItem.productoId,
        usuarioId: usuarioId,
        motivo: 'Eliminación manual de $productoNombre',
      );

      debugPrint('✅ CaducidadesBloc: Item eliminado exitosamente');
      emit(CaducidadesState.accionExitosa(mensaje: '$productoNombre eliminado correctamente', vehiculoId: vehiculoId));
    } catch (e) {
      debugPrint('❌ CaducidadesBloc: Error al eliminar item - $e');
      emit(CaducidadesState.error(mensaje: ErrorMapper.mensaje(e, accion: 'eliminar el item'), vehiculoId: vehiculoId));
    }
  }
}
