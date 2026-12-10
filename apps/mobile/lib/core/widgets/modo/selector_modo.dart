import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../features/auth/presentation/bloc/auth_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/modo_app.dart';

/// Modos disponibles para el usuario autenticado (vacío si no hay sesión)
List<ModoApp> modosDisponiblesDe(AuthState state) {
  if (state is! AuthAuthenticated) {
    return const <ModoApp>[];
  }
  return ModoApp.disponibles(state.user.roles);
}

/// Chip "Modo: X ▾" de la cabecera. Solo se pinta si el usuario tiene varios modos.
class SelectorModoChip extends StatelessWidget {
  const SelectorModoChip({super.key});

  @override
  Widget build(BuildContext context) {
    final List<ModoApp> modos = modosDisponiblesDe(context.watch<AuthBloc>().state);
    if (modos.length < 2) {
      return const SizedBox.shrink();
    }
    final ModoApp actual = ModoApp.deRuta(GoRouterState.of(context).matchedLocation);
    return Semantics(
      button: true,
      label: 'Cambiar de modo. Modo actual: ${actual.etiqueta}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => mostrarSelectorModo(context, modos: modos, actual: actual),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(actual.icono, size: 15, color: AppColors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  actual.etiqueta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.expand_more_rounded, size: 18, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hoja inferior "Cambiar de modo"
Future<void> mostrarSelectorModo(BuildContext context, {required List<ModoApp> modos, required ModoApp actual}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (BuildContext sheetContext) => _SelectorModoSheet(
      modos: modos,
      actual: actual,
      onElegir: (ModoApp modo) {
        Navigator.of(sheetContext).pop();
        if (modo != actual) {
          debugPrint('🔀 [SelectorModo] ${actual.name} → ${modo.name}');
          context.go(modo.ruta);
        }
      },
    ),
  );
}

class _SelectorModoSheet extends StatelessWidget {
  const _SelectorModoSheet({required this.modos, required this.actual, required this.onElegir});

  final List<ModoApp> modos;
  final ModoApp actual;
  final ValueChanged<ModoApp> onElegir;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.outline, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Cambiar de modo', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
            const SizedBox(height: 12),
            for (final ModoApp modo in modos) ...<Widget>[
              _ModoTarjeta(modo: modo, activo: modo == actual, onTap: () => onElegir(modo)),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 4),
            Text(
              'Las notificaciones de todos tus roles te llegan siempre, estés en el modo que estés.',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModoTarjeta extends StatelessWidget {
  const _ModoTarjeta({required this.modo, required this.activo, required this.onTap});

  final ModoApp modo;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: activo ? AppColors.primarySoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: activo ? AppColors.primary : AppColors.outline, width: activo ? 2 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(modo.icono, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(modo.etiqueta, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
                    const SizedBox(height: 2),
                    Text(modo.resumen, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                  ],
                ),
              ),
              if (activo) const Icon(Icons.check_circle_rounded, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
