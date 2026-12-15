import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/dialogs/professional_confirm_dialog.dart';
import '../../../../../core/widgets/dialogs/professional_result_dialog.dart';
import '../../cubit/anular_tramite_cubit.dart';

/// Barra inferior del detalle con el botón "Cancelar solicitud" (solo trámites pendientes).
/// Al anular cierra el detalle devolviendo `true` para que la lista se recargue.
class AnularTramiteBarra extends StatelessWidget {
  const AnularTramiteBarra.vacacion({super.key, required VacacionesEntity this.vacacion}) : ausencia = null;

  const AnularTramiteBarra.ausencia({super.key, required AusenciaEntity this.ausencia}) : vacacion = null;

  final VacacionesEntity? vacacion;
  final AusenciaEntity? ausencia;

  Future<void> _confirmar(BuildContext context) async {
    final AnularTramiteCubit cubit = context.read<AnularTramiteCubit>();
    final bool esVacacion = vacacion != null;
    final bool? confirmado = await showProfessionalConfirmDialog(
      context,
      title: '¿Cancelar solicitud?',
      message:
          'Esta acción anulará tu petición de ${esVacacion ? 'vacaciones' : 'ausencia'} pendiente '
          'y se avisará a coordinación.',
      icon: Icons.warning_rounded,
      iconColor: AppColors.error,
      confirmLabel: 'Sí, cancelar',
      cancelLabel: 'Volver',
    );
    if (confirmado != true) return;
    final VacacionesEntity? v = vacacion;
    final AusenciaEntity? a = ausencia;
    if (v != null) {
      await cubit.anularVacacion(v);
    } else if (a != null) {
      await cubit.anularAusencia(a);
    }
  }

  Future<void> _onEstado(BuildContext context, AnularTramiteState state) async {
    if (state.estado == AnularTramiteEstado.anulado) {
      await showProfessionalResultDialog(
        context,
        title: 'Solicitud cancelada',
        message: 'Tu solicitud se ha cancelado y coordinación ha sido avisada.',
        icon: Icons.check_circle_outline,
        iconColor: AppColors.success,
      );
      if (context.mounted) context.pop(true);
    } else if (state.estado == AnularTramiteEstado.error) {
      await showProfessionalResultDialog(
        context,
        title: 'No se pudo cancelar',
        message:
            '${state.error ?? 'Error desconocido'}\n\n'
            'Puede que la solicitud ya no esté pendiente. Vuelve a la lista para ver su estado actual.',
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AnularTramiteCubit, AnularTramiteState>(
      listener: _onEstado,
      builder: (BuildContext context, AnularTramiteState state) {
        final bool ocupado =
            state.estado == AnularTramiteEstado.anulando || state.estado == AnularTramiteEstado.anulado;
        return _BotonCancelar(ocupado: ocupado, onPressed: () => _confirmar(context));
      },
    );
  }
}

/// Botón contorneado rojo fijo abajo
class _BotonCancelar extends StatelessWidget {
  const _BotonCancelar({required this.ocupado, required this.onPressed});

  final bool ocupado;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: ocupado ? null : onPressed,
              icon: ocupado
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error),
                    )
                  : const Icon(Icons.cancel_outlined, size: 20),
              label: Text(
                ocupado ? 'Cancelando…' : 'Cancelar solicitud',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                disabledForegroundColor: AppColors.error.withValues(alpha: 0.6),
                backgroundColor: AppColors.surfaceCard,
                side: const BorderSide(color: AppColors.error, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
