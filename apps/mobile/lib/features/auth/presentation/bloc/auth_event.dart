import 'dart:async';

import 'package:equatable/equatable.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Eventos del AuthBloc
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Evento para iniciar sesión con email y contraseña
class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

/// Evento para iniciar sesión con DNI
class AuthSignInWithDniRequested extends AuthEvent {
  const AuthSignInWithDniRequested({
    required this.dni,
    required this.password,
  });

  final String dni;
  final String password;

  @override
  List<Object?> get props => [dni, password];
}

/// Evento para cerrar sesión
class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

/// Evento emitido cuando cambia el estado de autenticación
class AuthStateChanged extends AuthEvent {
  const AuthStateChanged(this.user);

  final UserEntity? user;

  @override
  List<Object?> get props => [user];
}

/// Evento para verificar sesión al iniciar la app
class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// Vuelve a buscar la ficha de personal del usuario autenticado.
///
/// Útil si la ficha se enlazó a la cuenta después de iniciar sesión.
/// [resultado] se completa con la ficha (o null si sigue sin haberla).
class AuthPersonalRecargaSolicitada extends AuthEvent {
  const AuthPersonalRecargaSolicitada(this.resultado);

  final Completer<TPersonalEntity?> resultado;

  @override
  List<Object?> get props => [resultado];
}
