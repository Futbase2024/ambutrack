import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/cupos_ausencia_repository.dart';
import 'package:ambutrack_web/features/cuadrante/excepciones_festivos/domain/repositories/excepcion_festivo_repository.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/cubit/calendario_laboral_state.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/personal_repository.dart';
import 'package:ambutrack_web/features/personal/horarios/domain/repositories/registro_horario_repository.dart';
import 'package:ambutrack_web/features/turnos/data/services/indisponibilidad_personal_loader.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/turnos_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Calendario laboral anual de un trabajador: turnos, ausencias, festivos,
/// horas fichadas y saldos. Carga el año entero y navega por meses sin recargar.
class CalendarioLaboralCubit extends Cubit<CalendarioLaboralState> {
  CalendarioLaboralCubit({
    required PersonalRepository personal,
    required TurnosRepository turnos,
    required RegistroHorarioRepository fichajes,
    required ExcepcionFestivoRepository festivos,
    required CuposAusenciaRepository cupos,
    IndisponibilidadPersonalLoader? indisponibilidad,
    DateTime? hoy,
  }) : _personal = personal,
       _turnos = turnos,
       _fichajes = fichajes,
       _festivos = festivos,
       _cupos = cupos,
       _indisponibilidad = indisponibilidad ?? IndisponibilidadPersonalLoader(),
       super(CalendarioLaboralState(anio: (hoy ?? DateTime.now()).year, mes: (hoy ?? DateTime.now()).month));

  final PersonalRepository _personal;
  final TurnosRepository _turnos;
  final RegistroHorarioRepository _fichajes;
  final ExcepcionFestivoRepository _festivos;
  final CuposAusenciaRepository _cupos;
  final IndisponibilidadPersonalLoader _indisponibilidad;

  /// Carga la plantilla y, si llega [personaId], abre su calendario
  Future<void> iniciar({String? personaId}) async {
    try {
      final List<PersonalEntity> lista = await _personal.getAll();
      lista.sort(_porActivoYNombre);
      final PersonalEntity? inicial = lista.where((PersonalEntity p) => p.id == personaId).firstOrNull;
      emit(state.copyWith(personal: lista, cargandoPersonal: false));
      if (inicial != null) {
        await seleccionar(inicial);
      }
    } catch (e) {
      debugPrint('❌ CalendarioLaboral: error cargando personal: $e');
      emit(state.copyWith(cargandoPersonal: false, error: 'No se pudo cargar el personal: $e'));
    }
  }

  Future<void> seleccionar(PersonalEntity? persona) async {
    if (persona == null) {
      emit(state.copyWith(limpiarPersona: true, dias: const <DateTime, DiaLaboral>{}));
      return;
    }
    emit(state.copyWith(persona: persona));
    await _cargarAnio();
  }

  void cambiarVista(VistaCalendario vista) => emit(state.copyWith(vista: vista));

  /// Abre un mes concreto en vista mensual (desde la vista anual)
  void abrirMes(int mes) => emit(state.copyWith(mes: mes, vista: VistaCalendario.mes));

  Future<void> anterior() => _desplazar(-1);

  Future<void> siguiente() => _desplazar(1);

  Future<void> hoy() async {
    final DateTime ahora = DateTime.now();
    await _irA(ahora.year, ahora.month);
  }

  /// Recarga sin pasar a "cargando" (tras crear, editar o borrar un turno)
  Future<void> recargar() => _cargarAnio(silencioso: true);

  Future<void> _desplazar(int paso) async {
    if (state.vista == VistaCalendario.anio) {
      await _irA(state.anio + paso, state.mes);
      return;
    }
    final DateTime destino = DateTime(state.anio, state.mes + paso);
    await _irA(destino.year, destino.month);
  }

  Future<void> _irA(int anio, int mes) async {
    final bool otroAnio = anio != state.anio;
    emit(state.copyWith(anio: anio, mes: mes));
    if (otroAnio) {
      await _cargarAnio();
    }
  }

  Future<void> _cargarAnio({bool silencioso = false}) async {
    final PersonalEntity? persona = state.persona;
    if (persona == null) {
      return;
    }
    final int anio = state.anio;
    emit(state.copyWith(cargando: !silencioso, limpiarError: true));
    try {
      final List<Object> datos = await Future.wait<Object>(<Future<Object>>[
        _turnos.getByPersonal(persona.id, desde: DateTime(anio)),
        _fichajesDelAnio(persona.id, anio),
        _indisponibilidad.cargarDePersonal(persona.id),
        _festivosDelAnio(anio),
        _cupos.getSaldos(personalId: persona.id, anio: anio),
      ]);
      final Map<DateTime, DiaLaboral> dias = CalendarioLaboralCalculator.construir(
        persona: persona,
        anio: anio,
        turnos: datos[0] as List<TurnoEntity>,
        fichajes: datos[1] as List<RegistroHorarioEntity>,
        periodos: datos[2] as List<PeriodoIndisponibilidad>,
        festivos: datos[3] as List<ExcepcionFestivoEntity>,
      );
      // La persona o el año pueden haber cambiado mientras se cargaba
      if (isClosed || state.persona?.id != persona.id || state.anio != anio) {
        return;
      }
      emit(state.copyWith(cargando: false, dias: dias, saldos: datos[4] as List<SaldoAusenciaEntity>));
    } catch (e) {
      debugPrint('❌ CalendarioLaboral: error cargando $anio de ${persona.nombreCompleto}: $e');
      if (!isClosed) {
        emit(state.copyWith(cargando: false, error: 'No se pudo cargar el calendario: $e'));
      }
    }
  }

  /// Por trimestres: un año de fichajes puede superar el límite de 1000 filas
  Future<List<RegistroHorarioEntity>> _fichajesDelAnio(String personalId, int anio) async {
    final List<List<RegistroHorarioEntity>> partes = await Future.wait(<Future<List<RegistroHorarioEntity>>>[
      for (int t = 0; t < 4; t++)
        _fichajes.getByPersonalIdAndDateRange(
          personalId,
          DateTime(anio, t * 3 + 1),
          DateTime(anio, t * 3 + 4).subtract(const Duration(milliseconds: 1)),
        ),
    ]);
    return partes.expand((List<RegistroHorarioEntity> p) => p).toList();
  }

  /// Festivos del año más los que se repiten cada año (guardados con otra fecha)
  Future<List<ExcepcionFestivoEntity>> _festivosDelAnio(int anio) async {
    final List<ExcepcionFestivoEntity> activas = await _festivos.getActivas();
    return activas
        .where(
          (ExcepcionFestivoEntity f) => f.repetirAnualmente || TurnoAusenciasChecker.soloFecha(f.fecha).year == anio,
        )
        .toList();
  }

  static int _porActivoYNombre(PersonalEntity a, PersonalEntity b) {
    if (a.activo != b.activo) {
      return a.activo ? -1 : 1;
    }
    return a.nombreCompleto.toUpperCase().compareTo(b.nombreCompleto.toUpperCase());
  }
}
