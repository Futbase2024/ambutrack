import 'package:equatable/equatable.dart';

/// Eventos base para HomeBloc
abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object> get props => <Object>[];
}

/// Evento para inicializar la página Home
///
/// Con [soloAvisos] (panel operativo) solo carga lo que necesitan los popups
/// (mantenimientos); el resto de KPI los calcula el propio panel.
class HomeStarted extends HomeEvent {
  const HomeStarted({this.soloAvisos = false});

  final bool soloAvisos;

  @override
  List<Object> get props => <Object>[soloAvisos];
}

/// Evento para refrescar los datos de la página Home
class HomeRefreshed extends HomeEvent {
  const HomeRefreshed();
}