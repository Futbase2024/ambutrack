import 'package:equatable/equatable.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Eventos del BLoC de traslados
abstract class TrasladosEvent extends Equatable {
  const TrasladosEvent();

  @override
  List<Object?> get props => [];
}

/// Evento para cargar traslados activos del conductor
class CargarTrasladosActivos extends TrasladosEvent {
  const CargarTrasladosActivos(this.idConductor);

  final String idConductor;

  @override
  List<Object?> get props => [idConductor];
}

/// Evento para cargar un traslado específico
///
/// [inicial] (opcional) se muestra al instante mientras llega el del servidor;
/// así el detalle funciona aunque no haya cobertura al abrirlo.
class CargarTraslado extends TrasladosEvent {
  const CargarTraslado(this.id, {this.inicial});

  final String id;
  final TrasladoEntity? inicial;

  @override
  List<Object?> get props => [id, inicial];
}

/// Evento para cambiar el estado de un traslado
class CambiarEstadoTraslado extends TrasladosEvent {
  const CambiarEstadoTraslado({
    required this.idTraslado,
    required this.nuevoEstado,
    required this.idUsuario,
    this.ubicacion,
    this.observaciones,
  });

  final String idTraslado;
  final EstadoTraslado nuevoEstado;
  final String idUsuario;
  final UbicacionEntity? ubicacion;
  final String? observaciones;

  @override
  List<Object?> get props => [
        idTraslado,
        nuevoEstado,
        idUsuario,
        ubicacion,
        observaciones,
      ];
}

/// Evento para refrescar los traslados
class RefrescarTraslados extends TrasladosEvent {
  const RefrescarTraslados();
}

// --------------------------------------------------------------------------
// Event Ledger: Nuevos eventos para Realtime sin polling
// --------------------------------------------------------------------------

/// Inicia el stream de eventos de traslados para el conductor autenticado
/// Este evento REEMPLAZA a IniciarStreamTrasladosActivos para eliminar polling
class IniciarStreamEventos extends TrasladosEvent {
  const IniciarStreamEventos(this.idConductor);

  final String idConductor;

  @override
  List<Object?> get props => [idConductor];
}

/// Evento recibido cuando llega un evento desde Realtime
/// Se dispara automáticamente cuando:
/// - Me asignan un traslado (assigned/reassigned)
/// - Me quitan un traslado (unassigned/reassigned a otro)
/// - Cambia el estado de un traslado mío (status_changed)
class EventoTrasladoRecibido extends TrasladosEvent {
  const EventoTrasladoRecibido(this.evento, this.idConductor);

  final TrasladoEventoEntity evento;
  final String idConductor;

  @override
  List<Object?> get props => [evento, idConductor];
}

/// Carga el histórico del conductor en un rango de fechas (todos los estados)
class CargarHistoricoTraslados extends TrasladosEvent {
  const CargarHistoricoTraslados({
    required this.idConductor,
    required this.desde,
    required this.hasta,
  });

  final String idConductor;
  final DateTime desde;
  final DateTime hasta;

  @override
  List<Object?> get props => <Object?>[idConductor, desde, hasta];
}
