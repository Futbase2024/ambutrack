import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_motivo_dialog.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../cubit/jt_traslado_detalle_cubit.dart';
import '../utils/jt_formato.dart';
import 'jt_asignar_sheet.dart';

/// Vehículo y conductor del traslado, con las acciones de tráfico permitidas por su estado
class JtRecursosTraslado extends StatelessWidget {
  const JtRecursosTraslado({super.key, required this.state});

  final JtTrasladoDetalleState state;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = state.traslado!;
    final bool porIniciar = GrupoTraslado.pendientes.contiene(t);
    final bool tieneRecursos = t.idPersonalConductor != null || t.idVehiculo != null;
    final bool cancelable = EstadoTraslado.fromValue(t.estado ?? 'pendiente')?.permiteCancelacion ?? false;
    final String? m = t.matriculaVehiculo;
    final bool libre = !state.procesando;
    return JefaturaSeccion(
      titulo: 'Vehículo y tripulación',
      icono: Icons.airport_shuttle_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          JefaturaDato(etiqueta: 'Vehículo', valor: (m == null || m.isEmpty) ? 'Sin vehículo' : m.toUpperCase()),
          JefaturaDato(etiqueta: 'Conductor', valor: _conductor(t)),
          if (porIniciar || cancelable) const SizedBox(height: 8),
          if (porIniciar)
            _Boton(
              texto: tieneRecursos ? 'Reasignar' : 'Asignar conductor y vehículo',
              icono: Icons.assignment_ind_outlined,
              color: AppColors.primary,
              onPressed: libre ? () => _asignar(context, t) : null,
            ),
          if (porIniciar && tieneRecursos)
            _Boton(
              texto: 'Desasignar',
              icono: Icons.person_remove_outlined,
              color: AppColors.warning,
              onPressed: libre ? () => _desasignar(context) : null,
            ),
          if (cancelable)
            _Boton(
              texto: 'Cancelar traslado',
              icono: Icons.cancel_outlined,
              color: AppColors.error,
              onPressed: libre ? () => _cancelar(context) : null,
            ),
        ],
      ),
    );
  }

  String _conductor(TrasladoEntity t) =>
      t.idPersonalConductor == null ? 'Sin conductor' : state.conductor ?? 'Conductor asignado';

  Future<void> _asignar(BuildContext context, TrasladoEntity t) async {
    final JtTrasladoDetalleCubit cubit = context.read<JtTrasladoDetalleCubit>();
    final JtAsignacion? a = await elegirAsignacion(context, traslado: t);
    if (a == null || !context.mounted) {
      return;
    }
    final String? error = await cubit.asignar(idConductor: a.conductorId, vehiculo: a.vehiculo);
    if (context.mounted) {
      await _resultado(
        context,
        error,
        ok: 'Traslado asignado',
        detalle: 'El conductor recibirá el aviso del servicio.',
      );
    }
  }

  Future<void> _desasignar(BuildContext context) async {
    final JtTrasladoDetalleCubit cubit = context.read<JtTrasladoDetalleCubit>();
    final bool? si = await showProfessionalConfirmDialog(
      context,
      title: '¿Desasignar el traslado?',
      message: 'Se quitarán el conductor y el vehículo y el traslado volverá a quedar pendiente.',
      confirmLabel: 'Desasignar',
      cancelLabel: 'Volver',
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.warning,
    );
    if (si != true || !context.mounted) {
      return;
    }
    final String? error = await cubit.desasignar();
    if (context.mounted) {
      await _resultado(context, error, ok: 'Traslado desasignado', detalle: 'El traslado vuelve a estar pendiente.');
    }
  }

  Future<void> _cancelar(BuildContext context) async {
    final JtTrasladoDetalleCubit cubit = context.read<JtTrasladoDetalleCubit>();
    final AuthState auth = context.read<AuthBloc>().state;
    final String? motivo = await pedirMotivoJefatura(
      context,
      titulo: 'Cancelar traslado',
      mensaje: 'Indica el motivo de la cancelación. Quedará en el historial del traslado.',
      confirmar: 'Cancelar traslado',
      icono: Icons.cancel_outlined,
    );
    if (motivo == null || auth is! AuthAuthenticated || !context.mounted) {
      return;
    }
    final String? error = await cubit.cancelar(motivo: motivo.trim(), usuarioId: auth.user.id);
    if (context.mounted) {
      await _resultado(context, error, ok: 'Traslado cancelado', detalle: 'El traslado se ha cancelado.');
    }
  }

  Future<void> _resultado(BuildContext context, String? error, {required String ok, required String detalle}) {
    return showProfessionalResultDialog(
      context,
      title: error == null ? ok : 'No se ha podido completar',
      message: error ?? detalle,
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }
}

class _Boton extends StatelessWidget {
  const _Boton({required this.texto, required this.icono, required this.color, required this.onPressed});

  final String texto;
  final IconData icono;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icono, color: color),
        label: Text(texto),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color.withValues(alpha: 0.5)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}
