import 'package:equatable/equatable.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Estados del BLoC de traslados
abstract class TrasladosState extends Equatable {
  const TrasladosState();

  @override
  List<Object?> get props => [];
}

/// Estado inicial
class TrasladosInitial extends TrasladosState {
  const TrasladosInitial();
}

/// Estado de carga
class TrasladosLoading extends TrasladosState {
  const TrasladosLoading();
}

/// Estado con traslados cargados
class TrasladosLoaded extends TrasladosState {
  const TrasladosLoaded({
    required this.traslados,
    this.trasladoSeleccionado,
    this.pacienteSeleccionado,
  });

  final List<TrasladoEntity> traslados;
  final TrasladoEntity? trasladoSeleccionado;
  final PacienteEntity? pacienteSeleccionado;

  @override
  List<Object?> get props => [traslados, trasladoSeleccionado, pacienteSeleccionado];

  TrasladosLoaded copyWith({
    List<TrasladoEntity>? traslados,
    TrasladoEntity? trasladoSeleccionado,
    PacienteEntity? pacienteSeleccionado,
    bool clearPaciente = false,
    bool clearTrasladoSeleccionado = false,
  }) {
    return TrasladosLoaded(
      traslados: traslados ?? this.traslados,
      trasladoSeleccionado: clearTrasladoSeleccionado ? null : (trasladoSeleccionado ?? this.trasladoSeleccionado),
      pacienteSeleccionado: clearPaciente ? null : (pacienteSeleccionado ?? this.pacienteSeleccionado),
    );
  }

  /// Lista con [actualizado] sustituyendo al traslado con el mismo id
  List<TrasladoEntity> reemplazar(TrasladoEntity actualizado) {
    return traslados.map((TrasladoEntity t) => t.id == actualizado.id ? actualizado : t).toList();
  }

  /// Obtiene un traslado específico de la lista por ID
  TrasladoEntity? getTrasladoById(String id) {
    for (final TrasladoEntity t in traslados) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Filtra traslados por estado
  List<TrasladoEntity> getTrasladosByEstado(EstadoTraslado estado) {
    return traslados.where((t) {
      final estadoActual = EstadoTraslado.fromValue(t.estado);
      return estadoActual == estado;
    }).toList();
  }

  /// Obtiene los traslados de hoy
  List<TrasladoEntity> getTrasladosDeHoy() {
    final hoy = DateTime.now();
    return traslados.where((t) {
      if (t.fecha == null) return false;
      return t.fecha!.year == hoy.year &&
          t.fecha!.month == hoy.month &&
          t.fecha!.day == hoy.day;
    }).toList();
  }
}

/// Estado cuando se está cambiando el estado de un traslado
class CambiandoEstadoTraslado extends TrasladosState {
  const CambiandoEstadoTraslado({
    required this.idTraslado,
    required this.estadoActual,
    required this.estadoNuevo,
  });

  final String idTraslado;
  final EstadoTraslado estadoActual;
  final EstadoTraslado estadoNuevo;

  @override
  List<Object?> get props => [idTraslado, estadoActual, estadoNuevo];
}

/// Estado de éxito al cambiar estado
class EstadoCambiadoSuccess extends TrasladosState {
  const EstadoCambiadoSuccess({
    required this.traslado,
    required this.estadoAnterior,
    this.pendienteSincronizar = false,
  });

  final TrasladoEntity traslado;
  final EstadoTraslado estadoAnterior;

  /// Guardado en el dispositivo: se enviará al recuperar la conexión
  final bool pendienteSincronizar;

  @override
  List<Object?> get props => [traslado, estadoAnterior, pendienteSincronizar];
}

/// Fallo al cambiar el estado (transitorio: después se restaura el estado previo)
class CambioEstadoFallido extends TrasladosState {
  const CambioEstadoFallido({required this.idTraslado, required this.mensaje});

  final String idTraslado;

  /// Mensaje ya traducido para el usuario (ErrorMapper)
  final String mensaje;

  @override
  List<Object?> get props => [idTraslado, mensaje];
}

/// Error que impide mostrar datos (no hay nada cargado)
class TrasladosError extends TrasladosState {
  const TrasladosError(this.message);

  /// Mensaje ya traducido para el usuario (ErrorMapper)
  final String message;

  @override
  List<Object?> get props => [message];
}

/// Aviso transitorio con datos en pantalla (después se re-emite el Loaded)
class TrasladosAviso extends TrasladosState {
  const TrasladosAviso(this.mensaje);

  final String mensaje;

  @override
  List<Object?> get props => [mensaje];
}

/// Estado cuando se asigna un nuevo traslado al conductor
class TrasladoAsignado extends TrasladosState {
  const TrasladoAsignado({
    required this.traslado,
    required this.esReasignacion,
  });

  final TrasladoEntity traslado;
  final bool esReasignacion;

  @override
  List<Object?> get props => [traslado, esReasignacion];
}

/// Estado cuando se desasigna un traslado del conductor
class TrasladoDesasignado extends TrasladosState {
  const TrasladoDesasignado({
    required this.traslado,
  });

  final TrasladoEntity traslado;

  @override
  List<Object?> get props => [traslado];
}

/// El traslado abierto ya no está disponible para el conductor: se ha borrado,
/// anulado, cancelado o ya no es visible (RLS). La pantalla de detalle se cierra.
class TrasladoNoDisponible extends TrasladosState {
  const TrasladoNoDisponible({required this.idTraslado, this.traslado, this.estado});

  final String idTraslado;

  /// Último dato conocido (para el resumen del diálogo)
  final TrasladoEntity? traslado;

  /// Estado final si sigue existiendo (anulado, cancelado...); null si ya no existe
  final EstadoTraslado? estado;

  @override
  List<Object?> get props => [idTraslado, traslado, estado];
}
