import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/jm_flota_repository.dart';

/// Tramos de urgencia de la lista de vencimientos
enum TramoVencimiento {
  vencidos('Vencidos'),
  semana('Próximos 7 días'),
  mes('Próximos 30 días'),
  posteriores('Más adelante');

  const TramoVencimiento(this.titulo);

  final String titulo;

  static TramoVencimiento de(AlertaMantenimientoEntity a) {
    if (a.dias < 0) {
      return TramoVencimiento.vencidos;
    }
    if (a.dias <= 7) {
      return TramoVencimiento.semana;
    }
    return a.dias <= 30 ? TramoVencimiento.mes : TramoVencimiento.posteriores;
  }
}

class JmVencimientosState extends Equatable {
  const JmVencimientosState({
    this.carga = CargaJefatura.cargando,
    this.alertas = const <AlertaMantenimientoEntity>[],
    this.tipo,
    this.guardando = false,
    this.error,
  });

  final CargaJefatura carga;

  /// Alertas abiertas con plazo, de la más urgente a la menos
  final List<AlertaMantenimientoEntity> alertas;

  /// Tipo filtrado (null = todos)
  final TipoAlertaMantenimiento? tipo;
  final bool guardando;
  final String? error;

  List<AlertaMantenimientoEntity> get visibles =>
      tipo == null ? alertas : alertas.where((AlertaMantenimientoEntity a) => a.tipo == tipo).toList();

  /// Tipos presentes en la lista, en el orden del enum
  List<TipoAlertaMantenimiento> get tipos => TipoAlertaMantenimiento.values
      .where((TipoAlertaMantenimiento t) => alertas.any((AlertaMantenimientoEntity a) => a.tipo == t))
      .toList();

  int contarTipo(TipoAlertaMantenimiento? t) =>
      t == null ? alertas.length : alertas.where((AlertaMantenimientoEntity a) => a.tipo == t).length;

  int contarTramo(TramoVencimiento t) =>
      alertas.where((AlertaMantenimientoEntity a) => TramoVencimiento.de(a) == t).length;

  JmVencimientosState copyWith({
    CargaJefatura? carga,
    List<AlertaMantenimientoEntity>? alertas,
    TipoAlertaMantenimiento? Function()? tipo,
    bool? guardando,
    String? error,
  }) {
    return JmVencimientosState(
      carga: carga ?? this.carga,
      alertas: alertas ?? this.alertas,
      tipo: tipo != null ? tipo() : this.tipo,
      guardando: guardando ?? this.guardando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, alertas, tipo, guardando, error];
}

/// Todos los vencimientos con plazo (ITV, seguros, homologaciones, revisiones) y su gestión
class JmVencimientosCubit extends Cubit<JmVencimientosState> {
  JmVencimientosCubit(this._flota) : super(const JmVencimientosState());

  final JmFlotaRepository _flota;

  Future<void> cargar() async {
    try {
      final List<AlertaMantenimientoEntity> todas = await _flota.getAlertas();
      final List<AlertaMantenimientoEntity> plazos =
          todas.where((AlertaMantenimientoEntity a) => a.abierta && a.esPlazo).toList()
            ..sort((AlertaMantenimientoEntity a, AlertaMantenimientoEntity b) => a.dias.compareTo(b.dias));
      emit(state.copyWith(carga: CargaJefatura.listo, alertas: plazos));
    } catch (e) {
      debugPrint('❌ [JmVencimientosCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se han podido cargar los vencimientos.'));
    }
  }

  void filtrar(TipoAlertaMantenimiento? tipo) => emit(state.copyWith(tipo: () => tipo));

  Future<bool> marcarVista(String id) => _gestionar(() => _flota.marcarAlertaVista(id));

  Future<bool> posponer(String id, DateTime hasta) => _gestionar(() => _flota.posponerAlerta(id, hasta));

  Future<bool> reactivar(String id) => _gestionar(() => _flota.reactivarAlerta(id));

  Future<bool> guardarNota(String id, String nota) =>
      _gestionar(() => _flota.guardarNotaAlerta(id, nota.trim().isEmpty ? null : nota.trim()));

  /// Tipos cuya fecha límite se puede cambiar en su origen (vehículo o mantenimiento)
  static bool fechaEditable(AlertaMantenimientoEntity a) => switch (a.tipo) {
    TipoAlertaMantenimiento.itv ||
    TipoAlertaMantenimiento.seguro ||
    TipoAlertaMantenimiento.homologacion ||
    TipoAlertaMantenimiento.mantenimientoVehiculo => a.vehiculoId != null,
    TipoAlertaMantenimiento.mantenimientoProgramado => a.entidadId != null,
    TipoAlertaMantenimiento.ordenAbierta || TipoAlertaMantenimiento.repuestoPendiente => false,
  };

  /// Cambia la fecha de vencimiento en su origen y recalcula las alertas
  Future<bool> cambiarFecha(AlertaMantenimientoEntity alerta, DateTime fecha) {
    return _gestionar(() async {
      if (alerta.tipo == TipoAlertaMantenimiento.mantenimientoProgramado) {
        final MantenimientoEntity? m = await _flota.getMantenimiento(alerta.entidadId!);
        if (m == null) {
          throw StateError('El mantenimiento ya no existe');
        }
        await _flota.updateMantenimiento(m.copyWith(fechaProgramada: fecha));
      } else {
        final VehiculoEntity? v = await _flota.getVehiculo(alerta.vehiculoId!);
        if (v == null) {
          throw StateError('El vehículo ya no existe');
        }
        await _flota.updateVehiculo(switch (alerta.tipo) {
          TipoAlertaMantenimiento.itv => v.copyWith(proximaItv: fecha),
          TipoAlertaMantenimiento.seguro => v.copyWith(fechaVencimientoSeguro: fecha),
          TipoAlertaMantenimiento.homologacion => v.copyWith(fechaVencimientoHomologacion: fecha),
          _ => v.copyWith(proximoMantenimiento: fecha),
        });
      }
      await _flota.refrescarAlertas();
    });
  }

  Future<bool> _gestionar(Future<void> Function() accion) async {
    emit(state.copyWith(guardando: true));
    try {
      await accion();
      await cargar();
      emit(state.copyWith(guardando: false));
      return true;
    } catch (e) {
      debugPrint('❌ [JmVencimientosCubit] Error al gestionar la alerta: $e');
      emit(state.copyWith(guardando: false, error: 'No se ha podido actualizar el vencimiento.'));
      return false;
    }
  }
}
