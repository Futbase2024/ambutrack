import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/jm_vencimientos_cubit.dart';

/// Ejecuta una acción de gestión, cierra la hoja de detalle y muestra el resultado en un diálogo
Future<void> ejecutarGestionVencimiento(
  BuildContext context,
  Future<bool> Function(JmVencimientosCubit cubit) accion,
  String exito,
) async {
  final JmVencimientosCubit cubit = context.read<JmVencimientosCubit>();
  final NavigatorState navigator = Navigator.of(context);
  final bool ok = await accion(cubit);
  navigator.pop();
  if (!navigator.mounted) {
    return;
  }
  await showProfessionalResultDialog(
    navigator.context,
    title: ok ? 'Vencimiento actualizado' : 'Error al actualizar',
    message: ok ? exito : cubit.state.error ?? 'No se ha podido actualizar el vencimiento.',
    icon: ok ? Icons.check_circle_outline : Icons.error_outline,
    iconColor: ok ? AppColors.success : AppColors.error,
  );
}

/// Botones de gestión de un vencimiento: marcar vista y posponer, o reactivar
class JmVencimientoAcciones extends StatelessWidget {
  const JmVencimientoAcciones({super.key, required this.alerta});

  final AlertaMantenimientoEntity alerta;

  Future<void> _posponer(BuildContext context) async {
    final DateTime hoy = DateTime.now();
    final DateTime manana = DateTime(hoy.year, hoy.month, hoy.day + 1);
    final DateTime? hasta = await showDatePicker(
      context: context,
      initialDate: DateTime(hoy.year, hoy.month, hoy.day + 7),
      firstDate: manana,
      lastDate: DateTime(hoy.year + 1, hoy.month, hoy.day),
      helpText: 'Posponer hasta',
      cancelText: 'Cancelar',
      confirmText: 'Posponer',
    );
    if (hasta == null || !context.mounted) {
      return;
    }
    await ejecutarGestionVencimiento(
      context,
      (JmVencimientosCubit c) => c.posponer(alerta.id, hasta),
      'No volverá a aparecer como pendiente hasta el ${DateFormat('d MMM y', 'es').format(hasta)}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool guardando = context.select((JmVencimientosCubit c) => c.state.guardando);
    if (alerta.estado != EstadoAlertaMantenimiento.activa) {
      return _Boton(
        relleno: false,
        icono: Icons.notifications_active_outlined,
        texto: 'Volver a dejar pendiente',
        onPressed: guardando
            ? null
            : () => ejecutarGestionVencimiento(
                context,
                (JmVencimientosCubit c) => c.reactivar(alerta.id),
                'El vencimiento vuelve a estar pendiente.',
              ),
      );
    }
    return Row(
      children: <Widget>[
        Expanded(
          child: _Boton(
            relleno: false,
            icono: Icons.visibility_outlined,
            texto: 'Marcar vista',
            onPressed: guardando
                ? null
                : () => ejecutarGestionVencimiento(
                    context,
                    (JmVencimientosCubit c) => c.marcarVista(alerta.id),
                    'Queda como vista; volverá a avisar si empeora.',
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Boton(
            relleno: true,
            icono: Icons.snooze_outlined,
            texto: 'Posponer',
            onPressed: guardando ? null : () => _posponer(context),
          ),
        ),
      ],
    );
  }
}

class _Boton extends StatelessWidget {
  const _Boton({required this.relleno, required this.icono, required this.texto, required this.onPressed});

  final bool relleno;
  final IconData icono;
  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle estilo = ButtonStyle(
      padding: const WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.symmetric(vertical: 14)),
      shape: WidgetStatePropertyAll<OutlinedBorder>(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    );
    return relleno
        ? FilledButton.icon(
            style: estilo.copyWith(backgroundColor: const WidgetStatePropertyAll<Color>(AppColors.primary)),
            onPressed: onPressed,
            icon: Icon(icono, size: 20),
            label: Text(texto),
          )
        : OutlinedButton.icon(style: estilo, onPressed: onPressed, icon: Icon(icono, size: 20), label: Text(texto));
  }
}
