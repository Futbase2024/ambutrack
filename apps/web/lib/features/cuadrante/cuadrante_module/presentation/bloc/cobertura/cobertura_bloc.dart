import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_calculator.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_event.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_state.dart';
import 'package:ambutrack_web/features/cuadrante/dotaciones/domain/repositories/dotaciones_repository.dart';
import 'package:ambutrack_web/features/cuadrante/excepciones_festivos/domain/repositories/excepcion_festivo_repository.dart';
import 'package:ambutrack_web/features/turnos/data/services/indisponibilidad_personal_loader.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/plantilla_turno_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/turnos_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Calcula la cobertura (puestos requeridos vs turnos) para las vistas
/// Calendario y Disponibilidad del cuadrante.
class CoberturaBloc extends Bloc<CoberturaEvent, CoberturaState> {
  CoberturaBloc({
    required TurnosRepository turnosRepository,
    required DotacionesRepository dotacionesRepository,
    required PlantillaTurnoRepository plantillaRepository,
    required ExcepcionFestivoRepository festivoRepository,
    IndisponibilidadPersonalLoader? indisponibilidadLoader,
  })  : _turnos = turnosRepository,
        _dotaciones = dotacionesRepository,
        _plantillas = plantillaRepository,
        _festivos = festivoRepository,
        _indisponibilidad = indisponibilidadLoader ?? IndisponibilidadPersonalLoader(),
        super(const CoberturaState()) {
    on<CoberturaCargaSolicitada>(_onCarga);
    on<CoberturaSeleccionCambiada>(_onSeleccion);
    on<CoberturaModoCambiado>(
      (CoberturaModoCambiado e, Emitter<CoberturaState> emit) => emit(state.copyWith(modo: e.modo)),
    );
    on<CoberturaDotacionVistaCambiada>(
      (CoberturaDotacionVistaCambiada e, Emitter<CoberturaState> emit) =>
          emit(state.copyWith(dotacionVista: () => e.dotacionId)),
    );
  }

  final TurnosRepository _turnos;
  final DotacionesRepository _dotaciones;
  final PlantillaTurnoRepository _plantillas;
  final ExcepcionFestivoRepository _festivos;
  final IndisponibilidadPersonalLoader _indisponibilidad;

  /// Catálogos que cambian poco: se cargan una vez por instancia
  List<DotacionEntity>? _cacheDotaciones;
  List<PlantillaTurnoEntity>? _cachePlantillas;

  Future<void> _onCarga(CoberturaCargaSolicitada e, Emitter<CoberturaState> emit) async {
    emit(state.copyWith(status: CoberturaStatus.cargando));
    try {
      final DateTime finExclusivo = DateTime(e.hasta.year, e.hasta.month, e.hasta.day + 1);
      final Future<List<DotacionEntity>> dotaciones =
          _cacheDotaciones != null ? Future<List<DotacionEntity>>.value(_cacheDotaciones) : _dotaciones.getAll();
      final Future<List<PlantillaTurnoEntity>> plantillas = _cachePlantillas != null
          ? Future<List<PlantillaTurnoEntity>>.value(_cachePlantillas)
          : _cargarPlantillas();
      final List<Object> datos = await Future.wait<Object>(<Future<Object>>[
        _turnos.getByDateRange(startDate: e.desde, endDate: finExclusivo),
        dotaciones,
        plantillas,
        _cargarFestivos(),
        _cargarPeriodos(e.desde, e.hasta),
      ]);
      _cacheDotaciones = datos[1] as List<DotacionEntity>;
      _cachePlantillas = datos[2] as List<PlantillaTurnoEntity>;

      final CoberturaPeriodo periodo = CoberturaCalculator.calcular(
        CoberturaInput(
          desde: e.desde,
          hasta: e.hasta,
          turnos: datos[0] as List<TurnoEntity>,
          dotaciones: _cacheDotaciones!,
          plantillas: _cachePlantillas!,
          festivos: datos[3] as List<ExcepcionFestivoEntity>,
          periodos: datos[4] as List<PeriodoIndisponibilidad>,
          personal: e.personal,
          contratoId: e.contratoId,
          dotacionId: e.dotacionId,
        ),
      );
      debugPrint(
        '📊 Cobertura ${periodo.desde}–${periodo.hasta}: ${periodo.total.programado}/${periodo.total.requerido}, '
        '${periodo.huecos} huecos, ${periodo.turnosSinDotacion} turnos sin dotación',
      );

      final DateTime? sel = state.fechaSeleccionada;
      final bool selEnRango = sel != null && periodo.dia(sel) != null;
      emit(
        state.copyWith(
          status: CoberturaStatus.listo,
          periodo: periodo,
          fechaSeleccionada: () => selEnRango ? sel : null,
        ),
      );
    } catch (err) {
      debugPrint('❌ CoberturaBloc: error al calcular cobertura: $err');
      emit(state.copyWith(status: CoberturaStatus.error, error: err.toString()));
    }
  }

  void _onSeleccion(CoberturaSeleccionCambiada e, Emitter<CoberturaState> emit) {
    emit(state.copyWith(fechaSeleccionada: () => e.fecha, dotacionSeleccionada: () => e.dotacionId));
  }

  Future<List<PlantillaTurnoEntity>> _cargarPlantillas() async {
    try {
      return await _plantillas.getAll();
    } catch (err) {
      debugPrint('⚠️ CoberturaBloc: sin plantillas de turno ($err), se deduce la franja del nombre');
      return <PlantillaTurnoEntity>[];
    }
  }

  Future<List<ExcepcionFestivoEntity>> _cargarFestivos() async {
    try {
      return await _festivos.getActivas();
    } catch (err) {
      debugPrint('⚠️ CoberturaBloc: no se pudieron cargar festivos ($err)');
      return <ExcepcionFestivoEntity>[];
    }
  }

  Future<List<PeriodoIndisponibilidad>> _cargarPeriodos(DateTime desde, DateTime hasta) async {
    try {
      return await _indisponibilidad.cargarEnRango(desde: desde, hasta: hasta);
    } catch (err) {
      debugPrint('⚠️ CoberturaBloc: no se pudieron cargar ausencias ($err)');
      return <PeriodoIndisponibilidad>[];
    }
  }
}
