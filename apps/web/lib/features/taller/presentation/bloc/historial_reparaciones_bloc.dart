import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/itv_revisiones/domain/repositories/itv_revision_repository.dart';
import 'package:ambutrack_web/features/mantenimiento/domain/repositories/mantenimiento_repository.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/orden_reparacion_repository.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_entrada.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_reparaciones_event.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_reparaciones_state.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/vehiculo_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// BLoC del historial unificado de flota: órdenes de reparación terminadas,
/// mantenimientos realizados e ITV/revisiones.
@injectable
class HistorialReparacionesBloc extends Bloc<HistorialReparacionesEvent, HistorialReparacionesState> {
  HistorialReparacionesBloc(this._ordenes, this._mantenimientos, this._itv, this._vehiculos)
    : super(const HistorialReparacionesInitial()) {
    on<HistorialReparacionesLoadRequested>(_onLoadRequested);
  }

  final OrdenReparacionRepository _ordenes;
  final MantenimientoRepository _mantenimientos;
  final ItvRevisionRepository _itv;
  final VehiculoRepository _vehiculos;

  /// Ejecuta [load] y devuelve null (registrando la fuente) si falla
  Future<T?> _safe<T>(String fuente, List<String> errores, Future<T> Function() load) async {
    try {
      return await load();
    } catch (e) {
      debugPrint('⚠️ HistorialReparacionesBloc: No se pudo cargar $fuente: $e');
      errores.add(fuente);
      return null;
    }
  }

  Future<List<MantenimientoEntity>> _loadMantenimientos() async {
    final Either<Exception, List<MantenimientoEntity>> r = await _mantenimientos.getAll();
    return r.fold((Exception e) => throw e, (List<MantenimientoEntity> l) => l);
  }

  Future<void> _onLoadRequested(
    HistorialReparacionesLoadRequested event,
    Emitter<HistorialReparacionesState> emit,
  ) async {
    debugPrint('🔧 HistorialReparacionesBloc: Cargando historial unificado');
    emit(const HistorialReparacionesLoading());
    final List<String> errores = <String>[];
    final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
      _safe('órdenes de reparación', errores, _ordenes.getAll),
      _safe('mantenimientos', errores, _loadMantenimientos),
      _safe('ITV y revisiones', errores, _itv.getAll),
      _safe('vehículos', errores, _vehiculos.getAll),
    ]);
    if (errores.length >= 3) {
      emit(HistorialReparacionesError(message: 'No se pudo cargar el historial (${errores.join(', ')}).'));
      return;
    }
    final List<VehiculoEntity> vehiculos = r[3] as List<VehiculoEntity>? ?? <VehiculoEntity>[];
    final List<HistorialEntrada> entradas = construirHistorial(
      ordenes: r[0] as List<OrdenReparacionEntity>? ?? <OrdenReparacionEntity>[],
      mantenimientos: r[1] as List<MantenimientoEntity>? ?? <MantenimientoEntity>[],
      itv: r[2] as List<ItvRevisionEntity>? ?? <ItvRevisionEntity>[],
      matriculas: <String, String>{for (final VehiculoEntity v in vehiculos) v.id: v.matricula},
    );
    debugPrint('✅ HistorialReparacionesBloc: ${entradas.length} entradas (errores: $errores)');
    emit(HistorialReparacionesLoaded(entradas: entradas, fuentesConError: errores));
  }
}
