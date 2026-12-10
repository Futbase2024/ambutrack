import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_planificacion_repository.dart';

class JmPlanificarState extends Equatable {
  const JmPlanificarState({
    required this.mes,
    required this.dia,
    this.carga = CargaJefatura.cargando,
    this.citas = const <CitaMantenimientoEntity>[],
    this.vehiculos = const <VehiculoEntity>[],
    this.talleres = const <TallerEntity>[],
    this.guardando = false,
    this.error,
  });

  /// Primer día del mes que se muestra
  final DateTime mes;

  /// Día seleccionado en el calendario
  final DateTime dia;
  final CargaJefatura carga;

  /// Citas del mes mostrado
  final List<CitaMantenimientoEntity> citas;
  final List<VehiculoEntity> vehiculos;
  final List<TallerEntity> talleres;
  final bool guardando;
  final String? error;

  List<CitaMantenimientoEntity> citasDe(DateTime d) =>
      citas.where((CitaMantenimientoEntity c) => mismoDia(c.fecha, d)).toList();

  JmPlanificarState copyWith({
    DateTime? mes,
    DateTime? dia,
    CargaJefatura? carga,
    List<CitaMantenimientoEntity>? citas,
    List<VehiculoEntity>? vehiculos,
    List<TallerEntity>? talleres,
    bool? guardando,
    String? error,
  }) {
    return JmPlanificarState(
      mes: mes ?? this.mes,
      dia: dia ?? this.dia,
      carga: carga ?? this.carga,
      citas: citas ?? this.citas,
      vehiculos: vehiculos ?? this.vehiculos,
      talleres: talleres ?? this.talleres,
      guardando: guardando ?? this.guardando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[mes, dia, carga, citas, vehiculos, talleres, guardando, error];
}

/// Mismo día natural (ignora la hora)
bool mismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Calendario mensual de mantenimientos/ITV y programación de citas
class JmPlanificarCubit extends Cubit<JmPlanificarState> {
  JmPlanificarCubit(this._planificacion, this._flota)
    : super(JmPlanificarState(mes: _primerDia(DateTime.now()), dia: _soloDia(DateTime.now())));

  final JmPlanificacionRepository _planificacion;
  final JmFlotaRepository _flota;

  static DateTime _soloDia(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _primerDia(DateTime d) => DateTime(d.year, d.month);

  /// Carga inicial: catálogos (vehículos y talleres) + agenda del mes
  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _flota.getVehiculos(),
        _planificacion.getTalleres(),
      ]);
      final List<VehiculoEntity> vehiculos =
          (r[0] as List<VehiculoEntity>).where((VehiculoEntity v) => v.estado != VehiculoEstado.baja).toList()
            ..sort((VehiculoEntity a, VehiculoEntity b) => a.matricula.compareTo(b.matricula));
      emit(state.copyWith(vehiculos: vehiculos, talleres: r[1] as List<TallerEntity>));
      await _cargarMes(state.mes);
    } catch (e) {
      debugPrint('❌ [JmPlanificarCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar la planificación.'));
    }
  }

  Future<void> _cargarMes(DateTime mes) async {
    final DateTime desde = _primerDia(mes);
    final DateTime hasta = DateTime(mes.year, mes.month + 1, 0);
    final List<CitaMantenimientoEntity> citas = await _planificacion.getAgenda(desde: desde, hasta: hasta);
    emit(state.copyWith(mes: desde, carga: CargaJefatura.listo, citas: citas));
  }

  /// Cambia de mes (+1 / -1) y selecciona su primer día (u hoy si es el mes actual)
  Future<void> moverMes(int delta) async {
    final DateTime mes = DateTime(state.mes.year, state.mes.month + delta);
    final DateTime hoy = _soloDia(DateTime.now());
    final DateTime dia = (hoy.year == mes.year && hoy.month == mes.month) ? hoy : mes;
    emit(state.copyWith(mes: mes, dia: dia, carga: CargaJefatura.cargando));
    try {
      await _cargarMes(mes);
    } catch (e) {
      debugPrint('❌ [JmPlanificarCubit] Error al cargar el mes: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar la agenda.'));
    }
  }

  /// Recarga la agenda del mes mostrado sin cambiar el día seleccionado
  Future<void> refrescar() async {
    try {
      await _cargarMes(state.mes);
    } catch (e) {
      debugPrint('❌ [JmPlanificarCubit] Error al refrescar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar la agenda.'));
    }
  }

  void seleccionarDia(DateTime dia) => emit(state.copyWith(dia: _soloDia(dia)));

  /// Programa una cita. Devuelve null si va bien o el mensaje de error.
  Future<String?> programar({
    required VehiculoEntity vehiculo,
    required TipoCitaMantenimiento tipo,
    required DateTime inicio,
    required DateTime fin,
    TallerEntity? taller,
    required bool avisarTrafico,
  }) async {
    emit(state.copyWith(guardando: true));
    try {
      await _planificacion.programarCita(
        vehiculoId: vehiculo.id,
        tipo: tipo,
        inicio: inicio,
        fin: fin,
        tallerId: taller?.id,
        avisarTrafico: avisarTrafico,
      );
      emit(state.copyWith(guardando: false, dia: _soloDia(inicio)));
      await _cargarMes(_primerDia(inicio));
      return null;
    } catch (e) {
      debugPrint('❌ [JmPlanificarCubit] Error al programar: $e');
      emit(state.copyWith(guardando: false));
      return e.toString().replaceFirst('Exception: ', '');
    }
  }
}
