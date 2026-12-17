import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/jm_incidencia_detalle_cubit.dart';
import '../utils/jm_formato.dart';

/// Hoja "Cambiar estado". Si [esPropia] (o modo mecánico), los estados que cierran quedan bloqueados.
Future<void> mostrarEstadoSheet(BuildContext context, {required bool esPropia}) {
  final JmIncidenciaDetalleCubit cubit = context.read<JmIncidenciaDetalleCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<JmIncidenciaDetalleCubit>.value(
      value: cubit,
      child: _EstadoSheet(esPropia: esPropia),
    ),
  );
}

class _EstadoSheet extends StatelessWidget {
  const _EstadoSheet({required this.esPropia});

  final bool esPropia;

  Future<void> _elegir(BuildContext context, EstadoIncidencia estado) async {
    final JmIncidenciaDetalleCubit cubit = context.read<JmIncidenciaDetalleCubit>();
    final NavigatorState navigator = Navigator.of(context);
    final bool ok = await cubit.actualizar(estado);
    navigator.pop();
    if (!navigator.mounted) {
      return;
    }
    await showProfessionalResultDialog(
      navigator.context,
      title: ok ? 'Estado actualizado' : 'Error al actualizar',
      message: ok
          ? 'La incidencia ha pasado a "${estado.nombre}".'
          : cubit.state.error ?? 'No se ha podido actualizar la incidencia.',
      icon: ok ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: ok ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final JmIncidenciaDetalleState state = context.watch<JmIncidenciaDetalleCubit>().state;
    final EstadoIncidencia? actual = state.incidencia?.estado;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('Cambiar estado', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
                ),
                IconButton(
                  onPressed: state.guardando ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.onSurfaceMuted,
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final EstadoIncidencia e in EstadoIncidencia.values)
              _OpcionEstado(
                estado: e,
                seleccionado: e == actual,
                bloqueado: esPropia && estadoCierra(e) && e != actual,
                onTap: state.guardando || e == actual ? null : () => _elegir(context, e),
              ),
            if (esPropia) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Resuelta y Cerrada las pone un jefe de mantenimiento o un administrador '
                '(nunca quien reportó la incidencia).',
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OpcionEstado extends StatelessWidget {
  const _OpcionEstado({required this.estado, required this.seleccionado, required this.bloqueado, this.onTap});

  final EstadoIncidencia estado;
  final bool seleccionado;
  final bool bloqueado;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: !bloqueado,
      onTap: bloqueado ? null : onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      tileColor: seleccionado ? AppColors.primarySoft : null,
      leading: Icon(
        seleccionado ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
        color: seleccionado ? AppColors.primary : AppColors.onSurfaceMuted,
      ),
      title: Text(estado.nombre, style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
      trailing: bloqueado ? const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.onSurfaceMuted) : null,
    );
  }
}
