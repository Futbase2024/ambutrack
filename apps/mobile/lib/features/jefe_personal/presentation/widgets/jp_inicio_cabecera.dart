import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import 'jp_formato.dart';

/// Cabecera del Inicio de Jefe de Personal: modo, saludo, fecha y acceso a Fichajes
class JpInicioCabecera extends StatelessWidget {
  const JpInicioCabecera({super.key});

  /// "CARLOS MENDOZA": nombre y primer apellido
  static String _nombre(AuthState s) {
    if (s is! AuthAuthenticated) {
      return '';
    }
    final String? apellido = s.personal?.apellidos.trim().split(' ').first;
    final String completo = s.personal != null
        ? '${s.personal!.nombre} ${apellido ?? ''}'
        : (s.user.nombreCompleto ?? '');
    return JpFormato.mayus(completo);
  }

  @override
  Widget build(BuildContext context) {
    final AuthState auth = context.watch<AuthBloc>().state;
    final String nombre = _nombre(auth);
    final bool variosModos = modosDisponiblesDe(auth).length > 1;
    final DateTime ahora = DateTime.now();
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (variosModos)
                      const SelectorModoChip()
                    else
                      Text(
                        'EMERTRACK · JEFE DE PERSONAL',
                        style: AppTextStyles.overline.copyWith(color: AppColors.primary),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      nombre.isEmpty ? JpFormato.saludo(ahora) : '${JpFormato.saludo(ahora)}, $nombre',
                      style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      JpFormato.fechaCompleta(ahora),
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const _BotonFichajes(),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotonFichajes extends StatelessWidget {
  const _BotonFichajes();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => context.push('/jefe-personal/fichajes'),
      icon: const Icon(Icons.schedule_rounded, size: 18, color: AppColors.primary),
      label: const Text('Fichajes'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.onSurface,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.outline),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
