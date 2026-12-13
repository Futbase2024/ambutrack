import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/checklist_repository.dart';
import 'checklist_event.dart';
import 'checklist_state.dart';

part 'checklist_bloc_borrador.dart';

/// BLoC para gestión de checklists de ambulancia
///
/// Maneja la creación, visualización y actualización de checklists
class ChecklistBloc extends Bloc<ChecklistEvent, ChecklistState> {
  ChecklistBloc({
    required ChecklistRepository repository,
  })  : _repository = repository,
        super(const ChecklistState.initial()) {
    on<ChecklistEvent>(_onEvent);
  }

  final ChecklistRepository _repository;
  final _uuid = const Uuid();

  /// Manejador principal de eventos
  Future<void> _onEvent(
    ChecklistEvent event,
    Emitter<ChecklistState> emit,
  ) async {
    await event.when(
      started: () => _onStarted(emit),
      cargarHistorial: (vehiculoId) => _onCargarHistorial(emit, vehiculoId),
      cargarPlantilla: (tipo) => _onCargarPlantilla(emit, tipo),
      iniciarNuevoChecklist: (vehiculoId, tipo) =>
          _onIniciarNuevoChecklist(emit, vehiculoId, tipo),
      actualizarItem: (index, resultado, observaciones) =>
          _onActualizarItem(emit, index, resultado, observaciones),
      guardarChecklist: (
        kilometraje,
        empresaId,
        realizadoPor,
        realizadoPorNombre,
        observacionesGenerales,
        firmaUrl,
      ) =>
          _onGuardarChecklist(
        emit,
        _DatosGuardado(
          kilometraje: kilometraje,
          empresaId: empresaId,
          realizadoPor: realizadoPor,
          realizadoPorNombre: realizadoPorNombre,
          observacionesGenerales: observacionesGenerales,
          firmaUrl: firmaUrl,
        ),
      ),
      cancelarChecklist: () => _onCancelarChecklist(emit),
      refrescarHistorial: () => _onRefrescarHistorial(emit),
      verDetalle: (checklistId) => _onVerDetalle(emit, checklistId),
    );
  }

  /// Evento: Started
  Future<void> _onStarted(Emitter<ChecklistState> emit) async {
    debugPrint('📋 ChecklistBloc: Iniciado');
    emit(const ChecklistState.initial());
  }

  /// Evento: Cargar historial de vehículo
  Future<void> _onCargarHistorial(
    Emitter<ChecklistState> emit,
    String vehiculoId,
  ) async {
    debugPrint('📋 ChecklistBloc: Cargando historial de vehículo $vehiculoId');
    emit(const ChecklistState.loading());

    try {
      final checklists = await _repository.getHistorialVehiculo(vehiculoId);
      debugPrint('✅ ChecklistBloc: ${checklists.length} checklists cargados');

      emit(
        ChecklistState.historialCargado(
          checklists: checklists,
          vehiculoId: vehiculoId,
        ),
      );
    } catch (e) {
      debugPrint('❌ ChecklistBloc: Error al cargar historial - $e');
      emit(
        ChecklistState.error(
          mensaje: ErrorMapper.mensaje(e, accion: 'cargar el historial de checklists'),
          vehiculoId: vehiculoId,
        ),
      );
    }
  }

  /// Evento: Cargar plantilla de items
  Future<void> _onCargarPlantilla(
    Emitter<ChecklistState> emit,
    TipoChecklist tipo,
  ) async {
    debugPrint('📋 ChecklistBloc: Cargando plantilla ${tipo.nombre}');
    // Este evento es interno, se usa dentro de iniciarNuevoChecklist
  }

  /// Evento: Iniciar nuevo checklist
  Future<void> _onIniciarNuevoChecklist(
    Emitter<ChecklistState> emit,
    String vehiculoId,
    TipoChecklist tipo,
  ) async {
    debugPrint('📋 ChecklistBloc: Iniciando nuevo checklist - Vehículo: $vehiculoId, Tipo: ${tipo.nombre}');
    emit(const ChecklistState.loading());

    try {
      // Cargar plantilla de items para el tipo de checklist
      final plantillaItems = await _repository.getPlantillaItems(tipo);
      debugPrint('✅ ChecklistBloc: ${plantillaItems.length} items en plantilla');

      // Todo empieza en OK salvo lo que fue N/A en el último checklist: el
      // técnico solo toca las excepciones (Falta / Dañado)
      final Set<String> noAplican = await _noAplicanAnteriores(vehiculoId, tipo);
      final resultados = resultadosIniciales(plantillaItems, noAplican);
      final observaciones = <int, String>{};

      emit(
        ChecklistState.creandoChecklist(
          vehiculoId: vehiculoId,
          tipo: tipo,
          items: plantillaItems,
          resultados: resultados,
          observaciones: observaciones,
        ),
      );
    } catch (e) {
      debugPrint('❌ ChecklistBloc: Error al iniciar checklist - $e');
      emit(
        ChecklistState.error(
          mensaje: ErrorMapper.mensaje(e, accion: 'cargar la plantilla del checklist'),
          vehiculoId: vehiculoId,
        ),
      );
    }
  }

  /// Nombres de los elementos marcados N/A en el último checklist del mismo
  /// vehículo y tipo. Si no hay o falla la consulta (sin conexión), conjunto vacío.
  Future<Set<String>> _noAplicanAnteriores(String vehiculoId, TipoChecklist tipo) async {
    try {
      final ChecklistVehiculoEntity? ultimo = await _repository.getUltimoChecklist(vehiculoId, tipo);
      return <String>{
        for (final ItemChecklistEntity item in ultimo?.items ?? const <ItemChecklistEntity>[])
          if (item.resultado == ResultadoItem.noAplica) item.itemNombre,
      };
    } catch (e) {
      debugPrint('⚠️ ChecklistBloc: Sin último checklist para heredar N/A - $e');
      return <String>{};
    }
  }

  /// Evento: Actualizar resultado de un item
  Future<void> _onActualizarItem(
    Emitter<ChecklistState> emit,
    int index,
    ResultadoItem resultado,
    String? observaciones,
  ) async {
    final _Borrador? borrador = _borradorActual();
    if (borrador == null) {
      debugPrint('⚠️ ChecklistBloc: No se puede actualizar item fuera del estado de creación');
      return;
    }
    debugPrint('📋 ChecklistBloc: Actualizando item $index - Resultado: ${resultado.nombre}');

    // Copiar mapas actuales y aplicar el cambio
    final nuevosResultados = Map<int, ResultadoItem>.from(borrador.resultados)..[index] = resultado;
    final nuevasObservaciones = Map<int, String>.from(borrador.observaciones);
    if (observaciones != null && observaciones.isNotEmpty) {
      nuevasObservaciones[index] = observaciones;
    } else {
      nuevasObservaciones.remove(index);
    }

    emit(
      ChecklistState.creandoChecklist(
        vehiculoId: borrador.vehiculoId,
        tipo: borrador.tipo,
        items: borrador.items,
        resultados: nuevosResultados,
        observaciones: nuevasObservaciones,
      ),
    );
    debugPrint('✅ ChecklistBloc: Item actualizado - ${nuevosResultados.length}/${borrador.items.length}');
  }

  /// Datos del estado `creandoChecklist`, o null si el BLoC está en otro estado
  _Borrador? _borradorActual() {
    return state.maybeWhen(
      creandoChecklist: (vehiculoId, tipo, items, resultados, observaciones) => _Borrador(
        vehiculoId: vehiculoId,
        tipo: tipo,
        items: items,
        resultados: resultados,
        observaciones: observaciones,
      ),
      orElse: () => null,
    );
  }

  /// Evento: Guardar checklist completo
  Future<void> _onGuardarChecklist(
    Emitter<ChecklistState> emit,
    _DatosGuardado datos,
  ) async {
    // Extraer el borrador del estado de creación (se restaura si algo falla,
    // para que el técnico no pierda el checklist ya rellenado)
    final ChecklistState estadoBorrador = state;
    final _Borrador? borrador = _borradorActual();

    if (borrador == null) {
      debugPrint('⚠️ ChecklistBloc: No se puede guardar fuera del estado de creación');
      return;
    }

    debugPrint('📋 ChecklistBloc: Guardando checklist...');

    // Validar que todos los items estén verificados y con observaciones si faltan
    final String? errorValidacion = borrador.validar();
    if (errorValidacion != null) {
      emit(ChecklistState.error(mensaje: errorValidacion, vehiculoId: borrador.vehiculoId));
      emit(estadoBorrador);
      return;
    }

    emit(const ChecklistState.guardando());

    try {
      final ChecklistVehiculoEntity checklist = borrador.construir(datos, _uuid);
      final ChecklistVehiculoEntity checklistGuardado = await _repository.crearChecklist(checklist);

      debugPrint('✅ ChecklistBloc: Checklist guardado exitosamente - ID: ${checklistGuardado.id}');
      emit(ChecklistState.checklistGuardado(checklist: checklistGuardado));
    } catch (e) {
      debugPrint('❌ ChecklistBloc: Error al guardar checklist - $e');
      emit(
        ChecklistState.error(
          mensaje: ErrorMapper.mensaje(e, accion: 'guardar el checklist'),
          vehiculoId: borrador.vehiculoId,
        ),
      );
      emit(estadoBorrador);
    }
  }

  /// Evento: Cancelar creación de checklist
  Future<void> _onCancelarChecklist(Emitter<ChecklistState> emit) async {
    state.maybeWhen(
      creandoChecklist: (vehiculoId, tipo, items, resultados, observaciones) {
        debugPrint('📋 ChecklistBloc: Cancelando creación de checklist');
        // Volver al historial del vehículo
        add(ChecklistEvent.cargarHistorial(vehiculoId: vehiculoId));
      },
      orElse: () {},
    );
  }

  /// Evento: Refrescar historial (pull-to-refresh)
  Future<void> _onRefrescarHistorial(Emitter<ChecklistState> emit) async {
    state.maybeWhen(
      historialCargado: (checklists, vehiculoId) {
        debugPrint('📋 ChecklistBloc: Refrescando historial');
        add(ChecklistEvent.cargarHistorial(vehiculoId: vehiculoId));
      },
      orElse: () {},
    );
  }

  /// Evento: Ver detalle de checklist guardado
  Future<void> _onVerDetalle(
    Emitter<ChecklistState> emit,
    String checklistId,
  ) async {
    debugPrint('📋 ChecklistBloc: Cargando detalle de checklist $checklistId');
    emit(const ChecklistState.loading());

    try {
      final checklist = await _repository.getById(checklistId);
      debugPrint('✅ ChecklistBloc: Detalle cargado');

      emit(ChecklistState.viendoDetalle(checklist: checklist));
    } catch (e) {
      debugPrint('❌ ChecklistBloc: Error al cargar detalle - $e');
      emit(
        ChecklistState.error(
          mensaje: ErrorMapper.mensaje(e, accion: 'cargar el detalle del checklist'),
        ),
      );
    }
  }
}
