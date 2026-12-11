import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Nombre (en mayúsculas) del usuario autenticado que entrega el material
String transferenciaResponsable(BuildContext context) {
  final AuthState s = context.read<AuthBloc>().state;
  if (s is! AuthAuthenticated) {
    return '—';
  }
  final String nombre = (s.user.displayName ?? '').trim();
  return (nombre.isEmpty ? s.user.email : nombre).toUpperCase();
}
