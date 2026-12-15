import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../features/auth/presentation/bloc/auth_state.dart';
import '../layouts/app_cabecera.dart';

/// Cabecera del Inicio de un modo de jefatura: saludo con el nombre (MAYÚSCULAS) y la fecha de hoy
class JefaturaCabeceraInicio extends StatelessWidget {
  const JefaturaCabeceraInicio({super.key, this.acciones = const <Widget>[]});

  final List<Widget> acciones;

  static String _nombre(AuthState auth) {
    if (auth is! AuthAuthenticated) {
      return '';
    }
    final String nombre = auth.personal?.nombreCompleto ?? auth.user.nombreCompleto ?? '';
    return nombre.trim().toUpperCase();
  }

  static String _saludo(DateTime ahora) {
    if (ahora.hour >= 6 && ahora.hour < 14) {
      return 'Buenos días';
    }
    return ahora.hour >= 14 && ahora.hour < 21 ? 'Buenas tardes' : 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    final String nombre = _nombre(context.watch<AuthBloc>().state);
    final DateTime ahora = DateTime.now();
    final String fecha = DateFormat("EEEE, d 'de' MMMM 'de' y", 'es').format(ahora);
    final String saludo = _saludo(ahora);
    return AppCabecera(
      titulo: nombre.isEmpty ? saludo : '$saludo, $nombre',
      subtitulo: '${fecha[0].toUpperCase()}${fecha.substring(1)}',
      mostrarAtras: false,
      acciones: acciones,
    );
  }
}
