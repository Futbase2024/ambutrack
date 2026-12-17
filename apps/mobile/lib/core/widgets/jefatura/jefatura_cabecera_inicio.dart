import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../features/auth/presentation/bloc/auth_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../layouts/app_cabecera.dart';
import 'jefatura_stitch.dart';

/// Cabecera del Inicio de un modo de jefatura: saludo con el nombre (MAYÚSCULAS) y la fecha de hoy.
///
/// Con [etiqueta] usa el diseño Stitch: `EMERTRACK · MODO` en azul, saludo en dos líneas si
/// hace falta y fecha debajo.
class JefaturaCabeceraInicio extends StatelessWidget {
  const JefaturaCabeceraInicio({super.key, this.acciones = const <Widget>[], this.etiqueta});

  final List<Widget> acciones;

  /// Nombre del modo para la línea superior ("Jefe de Mantenimiento")
  final String? etiqueta;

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
    final String titulo = nombre.isEmpty ? saludo : '$saludo, $nombre';
    final String subtitulo = '${fecha[0].toUpperCase()}${fecha.substring(1)}';
    final String? e = etiqueta;
    if (e == null) {
      return AppCabecera(titulo: titulo, subtitulo: subtitulo, mostrarAtras: false, acciones: acciones);
    }
    return _CabeceraStitch(etiqueta: e, titulo: titulo, subtitulo: subtitulo, acciones: acciones);
  }
}

class _CabeceraStitch extends StatelessWidget {
  const _CabeceraStitch({
    required this.etiqueta,
    required this.titulo,
    required this.subtitulo,
    required this.acciones,
  });

  final String etiqueta;
  final String titulo;
  final String subtitulo;
  final List<Widget> acciones;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'EMERTRACK · ${etiqueta.toUpperCase()}',
                      style: JefaturaTexto.labelSm.copyWith(color: AppColors.primary, letterSpacing: 0.6),
                    ),
                    const SizedBox(height: 4),
                    Text(titulo, style: JefaturaTexto.headlineMd),
                    const SizedBox(height: 4),
                    Text(subtitulo, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
                  ],
                ),
              ),
              if (acciones.isNotEmpty) ...<Widget>[
                const SizedBox(width: 8),
                // Apiladas para que el saludo conserve el ancho (botón del modo + selector de modo)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    for (int i = 0; i < acciones.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: 8),
                      acciones[i],
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
