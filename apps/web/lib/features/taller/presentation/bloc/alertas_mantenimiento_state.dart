import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_event.dart';
import 'package:equatable/equatable.dart';

/// Estados del AlertasMantenimientoBloc
abstract class AlertasMantenimientoState extends Equatable {
  const AlertasMantenimientoState();

  @override
  List<Object?> get props => <Object?>[];
}

class AlertasMantenimientoInitial extends AlertasMantenimientoState {
  const AlertasMantenimientoInitial();
}

class AlertasMantenimientoLoading extends AlertasMantenimientoState {
  const AlertasMantenimientoLoading();
}

/// Alertas cargadas. Los resultados de acciones heredan de este estado para
/// que la rejilla siga mostrando los datos.
class AlertasMantenimientoLoaded extends AlertasMantenimientoState {
  const AlertasMantenimientoLoaded({required this.alertas, this.refrescoFallido = false});

  /// Abiertas + resueltas recientes, ordenadas por estado, severidad y urgencia
  final List<AlertaMantenimientoEntity> alertas;

  /// No se pudo recalcular en el servidor: se muestran los datos del último cálculo
  final bool refrescoFallido;

  @override
  List<Object?> get props => <Object?>[alertas, refrescoFallido];
}

class AlertasMantenimientoAccionSuccess extends AlertasMantenimientoLoaded {
  AlertasMantenimientoAccionSuccess({required super.alertas, required this.accion})
    : timestamp = DateTime.now().microsecondsSinceEpoch;

  final AccionAlertaMantenimiento accion;
  final int timestamp;

  @override
  List<Object?> get props => <Object?>[alertas, accion, timestamp];
}

class AlertasMantenimientoAccionFailure extends AlertasMantenimientoLoaded {
  AlertasMantenimientoAccionFailure({required super.alertas, required this.accion, required this.message})
    : timestamp = DateTime.now().microsecondsSinceEpoch;

  final AccionAlertaMantenimiento accion;
  final String message;
  final int timestamp;

  @override
  List<Object?> get props => <Object?>[alertas, accion, message, timestamp];
}

class AlertasMantenimientoError extends AlertasMantenimientoState {
  const AlertasMantenimientoError({required this.message});

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}
