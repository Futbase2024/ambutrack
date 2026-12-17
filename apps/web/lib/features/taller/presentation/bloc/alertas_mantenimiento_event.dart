import 'package:equatable/equatable.dart';

/// Eventos del AlertasMantenimientoBloc
abstract class AlertasMantenimientoEvent extends Equatable {
  const AlertasMantenimientoEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Recalcula las alertas en el servidor y las carga
class AlertasMantenimientoLoadRequested extends AlertasMantenimientoEvent {
  const AlertasMantenimientoLoadRequested();
}

/// Acción de gestión sobre una alerta
enum AccionAlertaMantenimiento { marcarVista, posponer, reactivar, nota }

class AlertasMantenimientoAccionRequested extends AlertasMantenimientoEvent {
  const AlertasMantenimientoAccionRequested({required this.id, required this.accion, this.hasta, this.nota});

  final String id;
  final AccionAlertaMantenimiento accion;

  /// Fecha hasta la que se pospone (solo [AccionAlertaMantenimiento.posponer])
  final DateTime? hasta;
  final String? nota;

  @override
  List<Object?> get props => <Object?>[id, accion, hasta, nota];
}

/// Misma acción sobre varias alertas (se aplica una a una con `fn_gestionar_alerta_mantenimiento`)
class AlertasMantenimientoAccionMasivaRequested extends AlertasMantenimientoEvent {
  const AlertasMantenimientoAccionMasivaRequested({required this.ids, required this.accion, this.hasta, this.nota});

  final List<String> ids;
  final AccionAlertaMantenimiento accion;
  final DateTime? hasta;
  final String? nota;

  @override
  List<Object?> get props => <Object?>[ids, accion, hasta, nota];
}
