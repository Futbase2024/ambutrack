import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/taller_repository.dart';
import '../utils/taller_formato.dart';

class TallerOrdenDetalleState extends Equatable {
  const TallerOrdenDetalleState({
    this.carga = CargaJefatura.cargando,
    this.orden,
    this.repuestos = const <RepuestoOrdenEntity>[],
    this.historial = const <CambioEstadoOrdenEntity>[],
    this.guardando = false,
    this.error,
  });

  final CargaJefatura carga;
  final OrdenReparacionEntity? orden;
  final List<RepuestoOrdenEntity> repuestos;

  /// Cambios de estado (quién y cuándo), más antiguo primero
  final List<CambioEstadoOrdenEntity> historial;
  final bool guardando;
  final String? error;

  TallerOrdenDetalleState copyWith({
    CargaJefatura? carga,
    OrdenReparacionEntity? orden,
    List<RepuestoOrdenEntity>? repuestos,
    List<CambioEstadoOrdenEntity>? historial,
    bool? guardando,
    String? error,
  }) {
    return TallerOrdenDetalleState(
      carga: carga ?? this.carga,
      orden: orden ?? this.orden,
      repuestos: repuestos ?? this.repuestos,
      historial: historial ?? this.historial,
      guardando: guardando ?? this.guardando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, orden, repuestos, historial, guardando, error];
}

/// Ficha de una orden: estado, trabajo realizado, mecánico y repuestos
class TallerOrdenDetalleCubit extends Cubit<TallerOrdenDetalleState> {
  TallerOrdenDetalleCubit(this._repo) : super(const TallerOrdenDetalleState());

  final TallerRepository _repo;

  Future<void> cargar(String id) async {
    try {
      final OrdenReparacionEntity? orden = await _repo.getOrden(id);
      if (orden == null) {
        emit(const TallerOrdenDetalleState(carga: CargaJefatura.error, error: 'La orden no existe.'));
        return;
      }
      final List<RepuestoOrdenEntity> repuestos = await _repo.getRepuestos(id);
      emit(TallerOrdenDetalleState(carga: CargaJefatura.listo, orden: orden, repuestos: repuestos));
      await _cargarHistorial(id);
    } catch (e) {
      debugPrint('❌ [TallerOrdenDetalleCubit] Error al cargar $id: $e');
      emit(const TallerOrdenDetalleState(carga: CargaJefatura.error, error: 'No se ha podido cargar la orden.'));
    }
  }

  Future<void> _cargarHistorial(String id) async {
    try {
      emit(state.copyWith(historial: await _repo.getHistorial(id)));
    } catch (e) {
      // Informativa: si falla, la ficha sigue siendo usable
      debugPrint('⚠️ [TallerOrdenDetalleCubit] Historial no disponible: $e');
    }
  }

  /// Ejecuta [accion] con el indicador de guardado. true si ha ido bien
  Future<bool> _guardar(Future<void> Function() accion, String porDefecto) async {
    emit(state.copyWith(guardando: true));
    try {
      await accion();
      emit(state.copyWith(guardando: false));
      return true;
    } catch (e) {
      debugPrint('❌ [TallerOrdenDetalleCubit] $e');
      emit(state.copyWith(guardando: false, error: mensajeErrorTaller(e, porDefecto)));
      return false;
    }
  }

  Future<bool> cambiarEstado(EstadoOrdenReparacion estado) async {
    final OrdenReparacionEntity? o = state.orden;
    if (o == null) {
      return false;
    }
    return _guardar(() async {
      emit(state.copyWith(orden: await _repo.cambiarEstado(o.id, estado), guardando: true));
      await _cargarHistorial(o.id);
    }, 'No se ha podido cambiar el estado.');
  }

  /// Guarda trabajos realizados, horas de mano de obra y km de salida
  Future<bool> guardarTrabajo({required String trabajos, double? horas, int? kmSalida}) async {
    final OrdenReparacionEntity? o = state.orden;
    if (o == null) {
      return false;
    }
    return _guardar(() async {
      final OrdenReparacionEntity guardada = await _repo.actualizarOrden(
        o.copyWith(
          trabajosRealizados: trabajos.trim(),
          manoObraHoras: horas,
          kilometrajeSalida: kmSalida,
          updatedAt: DateTime.now(),
        ),
      );
      emit(state.copyWith(orden: guardada, guardando: true));
    }, 'No se ha podido guardar el trabajo.');
  }

  /// Asigna la orden a un mecánico (la BD le avisa)
  Future<bool> asignar(MecanicoTallerEntity mecanico) async {
    final OrdenReparacionEntity? o = state.orden;
    if (o == null) {
      return false;
    }
    return _guardar(() async {
      final OrdenReparacionEntity guardada = await _repo.actualizarOrden(
        o.copyWith(mecanicoAsignado: mecanico.id, mecanicoNombre: mecanico.nombre, updatedAt: DateTime.now()),
      );
      emit(state.copyWith(orden: guardada, guardando: true));
    }, 'No se ha podido asignar la orden.');
  }

  Future<bool> anadirRepuesto({
    required String descripcion,
    required int cantidad,
    required double precio,
    String? repuestoId,
    String? referencia,
  }) async {
    final OrdenReparacionEntity? o = state.orden;
    if (o == null) {
      return false;
    }
    return _guardar(() async {
      await _repo.crearRepuesto(
        RepuestoOrdenEntity(
          id: const Uuid().v4(),
          ordenId: o.id,
          descripcion: descripcion.trim(),
          referencia: referencia,
          cantidad: cantidad,
          precioUnitario: precio,
          repuestoId: repuestoId,
          createdAt: DateTime.now(),
        ),
      );
      await _refrescarRepuestos(o.id);
    }, 'No se ha podido añadir el repuesto.');
  }

  /// Avanza el repuesto (pedido, recibido, instalado). Instalado descuenta stock en la BD
  Future<bool> cambiarEstadoRepuesto(RepuestoOrdenEntity r, EstadoRepuesto estado) async {
    final DateTime ahora = DateTime.now();
    return _guardar(() async {
      await _repo.actualizarRepuesto(
        r.copyWith(
          estado: estado,
          fechaPedido: estado == EstadoRepuesto.pedido ? ahora : null,
          fechaRecibido: estado == EstadoRepuesto.recibido ? ahora : null,
        ),
      );
      await _refrescarRepuestos(r.ordenId);
    }, 'No se ha podido actualizar el repuesto.');
  }

  Future<bool> eliminarRepuesto(RepuestoOrdenEntity r) {
    return _guardar(() async {
      await _repo.eliminarRepuesto(r.id);
      await _refrescarRepuestos(r.ordenId);
    }, 'No se ha podido quitar el repuesto.');
  }

  /// Repuestos y orden (el coste de repuestos lo recalcula la BD)
  Future<void> _refrescarRepuestos(String ordenId) async {
    final List<RepuestoOrdenEntity> repuestos = await _repo.getRepuestos(ordenId);
    final OrdenReparacionEntity? orden = await _repo.getOrden(ordenId);
    emit(state.copyWith(repuestos: repuestos, orden: orden, guardando: true));
  }

  /// Catálogo del taller para elegir repuesto
  Future<List<RepuestoTallerEntity>> catalogo() => _repo.getCatalogo();

  /// Mecánicos a los que se puede asignar
  Future<List<MecanicoTallerEntity>> mecanicos() => _repo.getMecanicos();
}
