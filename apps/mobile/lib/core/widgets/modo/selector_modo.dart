import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../features/auth/presentation/bloc/auth_state.dart';
import '../../../features/jefe_personal/domain/repositories/jefatura_personal_repository.dart';
import '../../di/injection.dart';
import '../../services/preferencias_dispositivo_service.dart';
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
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(999)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(actual.icono, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  actual.etiqueta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.expand_more_rounded, size: 16, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// "NOMBRE · categoría y jefaturas" para la cabecera de la hoja
String _quienSoy(AuthState state, List<ModoApp> modos) {
  if (state is! AuthAuthenticated) {
    return '';
  }
  final String nombre = (state.personal?.nombreCompleto ?? state.user.nombreCompleto ?? '').trim().toUpperCase();
  final List<String> roles = <String>[
    if ((state.personal?.categoria ?? '').trim().isNotEmpty) state.personal!.categoria!.trim(),
    for (final ModoApp m in modos)
      if (m != ModoApp.operativo) m.etiqueta,
  ];
  final String rolesTxt = roles.length < 2
      ? roles.join()
      : '${roles.sublist(0, roles.length - 1).join(', ')} y ${roles.last}';
  return <String>[nombre, rolesTxt].where((String t) => t.isNotEmpty).join(' · ');
}

/// Solicitudes pendientes para la tarjeta de Jefe de Personal (null si falla)
Future<int?> _contarPendientes() async {
  try {
    return await getIt<JefaturaPersonalRepository>().contarPendientes();
  } catch (e) {
    debugPrint('⚠️ [SelectorModo] No se pudieron contar las pendientes: $e');
    return null;
  }
}

/// Hoja inferior "Cambiar de modo"
Future<void> mostrarSelectorModo(BuildContext context, {required List<ModoApp> modos, required ModoApp actual}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (BuildContext sheetContext) => _SelectorModoSheet(
      modos: modos,
      actual: actual,
      quien: _quienSoy(context.read<AuthBloc>().state, modos),
      pendientes: modos.contains(ModoApp.jefePersonal) ? _contarPendientes() : null,
      onElegir: (ModoApp modo) {
        Navigator.of(sheetContext).pop();
        final AuthState authState = context.read<AuthBloc>().state;
        if (authState is AuthAuthenticated) {
          unawaited(getIt<PreferenciasDispositivoService>().guardarUltimoModo(authState.user.id, modo.name));
        }
        if (modo != actual) {
          debugPrint('🔀 [SelectorModo] ${actual.name} → ${modo.name}');
          context.go(modo.ruta);
        }
      },
    ),
  );
}

class _SelectorModoSheet extends StatelessWidget {
  const _SelectorModoSheet({
    required this.modos,
    required this.actual,
    required this.quien,
    required this.onElegir,
    this.pendientes,
  });

  final List<ModoApp> modos;
  final ModoApp actual;
  final String quien;
  final Future<int?>? pendientes;
  final ValueChanged<ModoApp> onElegir;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
            const SizedBox(height: 8),
            _SheetCabecera(quien: quien),
            const SizedBox(height: 16),
            for (final ModoApp modo in modos) ...<Widget>[
              _ModoTarjeta(
                modo: modo,
                activo: modo == actual,
                pendientes: modo == ModoApp.jefePersonal ? pendientes : null,
                onTap: () => onElegir(modo),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 4),
            const _NotaNotificaciones(),
          ],
        ),
      ),
    );
  }
}

class _SheetCabecera extends StatelessWidget {
  const _SheetCabecera({required this.quien});

  final String quien;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Cambiar de modo', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
              if (quien.isNotEmpty)
                Text(quien, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted, fontSize: 13)),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Cerrar',
          icon: const Icon(Icons.close_rounded, color: AppColors.onSurfaceMuted),
        ),
      ],
    );
  }
}

class _NotaNotificaciones extends StatelessWidget {
  const _NotaNotificaciones();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.notifications_active_outlined, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Las notificaciones de todos tus roles te llegan siempre; cada una indica a qué rol pertenece.',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModoTarjeta extends StatelessWidget {
  const _ModoTarjeta({required this.modo, required this.activo, required this.onTap, this.pendientes});

  final ModoApp modo;
  final bool activo;
  final VoidCallback onTap;
  final Future<int?>? pendientes;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: activo,
      child: Material(
        color: activo ? AppColors.primarySoft.withValues(alpha: 0.6) : AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: activo ? AppColors.primary : AppColors.outline, width: activo ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: activo ? AppColors.primary : AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(modo.icono, size: 22, color: activo ? Colors.white : AppColors.onSurface),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ModoTextos(modo: modo, activo: activo, pendientes: pendientes),
                ),
                if (activo) const Icon(Icons.check_circle_rounded, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModoTextos extends StatelessWidget {
  const _ModoTextos({required this.modo, required this.activo, this.pendientes});

  final ModoApp modo;
  final bool activo;
  final Future<int?>? pendientes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          modo.etiqueta,
          style: AppTextStyles.subtitle.copyWith(color: activo ? AppColors.onPrimarySoft : AppColors.onSurface),
        ),
        const SizedBox(height: 2),
        FutureBuilder<int?>(
          future: pendientes,
          builder: (BuildContext context, AsyncSnapshot<int?> snap) {
            final int? n = snap.data;
            return Text(
              n == null || n == 0 ? modo.resumen : '${modo.resumen} ($n ${n == 1 ? 'pendiente' : 'pendientes'})',
              style: AppTextStyles.bodySmall.copyWith(color: activo ? AppColors.onSurface : AppColors.onSurfaceMuted),
            );
          },
        ),
      ],
    );
  }
}
