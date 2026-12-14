import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:equatable/equatable.dart';

/// Eventos del BLoC de personal
abstract class PersonalEvent extends Equatable {
  const PersonalEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Solicita cargar todo el personal
class PersonalLoadRequested extends PersonalEvent {
  const PersonalLoadRequested();
}

/// Solicita refrescar el personal
class PersonalRefreshRequested extends PersonalEvent {
  const PersonalRefreshRequested();
}

/// Solicita crear nuevo personal
///
/// [clave] (opcional) crea o cambia la clave de acceso; [rolAcceso] se usa solo
/// si hay que crear la cuenta.
class PersonalCreateRequested extends PersonalEvent {
  const PersonalCreateRequested({required this.persona, this.clave, this.rolAcceso});

  final PersonalEntity persona;
  final String? clave;
  final String? rolAcceso;

  @override
  List<Object?> get props => <Object?>[persona, clave, rolAcceso];
}

/// Solicita actualizar personal existente
///
/// [clave] (opcional) crea o cambia la clave de acceso; [rolAcceso] se usa solo
/// si hay que crear la cuenta.
class PersonalUpdateRequested extends PersonalEvent {
  const PersonalUpdateRequested({
    required this.persona,
    this.clave,
    this.rolAcceso,
    this.estadoCambiado = false,
  });

  final PersonalEntity persona;
  final String? clave;
  final String? rolAcceso;

  /// Ha cambiado activo/inactivo: hay que bloquear o reactivar la cuenta de acceso
  final bool estadoCambiado;

  @override
  List<Object?> get props => <Object?>[persona, clave, rolAcceso, estadoCambiado];
}

/// Solicita eliminar personal
class PersonalDeleteRequested extends PersonalEvent {
  const PersonalDeleteRequested({required this.id});

  final String id;

  @override
  List<Object?> get props => <Object?>[id];
}
