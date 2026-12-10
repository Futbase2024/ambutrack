import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Eventos del RepuestoTallerBloc
abstract class RepuestoTallerEvent extends Equatable {
  const RepuestoTallerEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Cargar el catálogo de repuestos
class RepuestoTallerLoadRequested extends RepuestoTallerEvent {
  const RepuestoTallerLoadRequested();
}

/// Crear un repuesto
class RepuestoTallerCreateRequested extends RepuestoTallerEvent {
  const RepuestoTallerCreateRequested({required this.repuesto});

  final RepuestoTallerEntity repuesto;

  @override
  List<Object?> get props => <Object?>[repuesto];
}

/// Actualizar un repuesto
class RepuestoTallerUpdateRequested extends RepuestoTallerEvent {
  const RepuestoTallerUpdateRequested({required this.repuesto});

  final RepuestoTallerEntity repuesto;

  @override
  List<Object?> get props => <Object?>[repuesto];
}

/// Eliminar un repuesto
class RepuestoTallerDeleteRequested extends RepuestoTallerEvent {
  const RepuestoTallerDeleteRequested({required this.id});

  final String id;

  @override
  List<Object?> get props => <Object?>[id];
}
