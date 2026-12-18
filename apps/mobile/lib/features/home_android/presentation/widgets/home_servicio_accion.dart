import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/buttons/slide_to_confirm.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../servicios/presentation/bloc/traslados_bloc.dart';
import '../../../servicios/presentation/bloc/traslados_state.dart';
import '../../../servicios/presentation/widgets/cambio_estado/cambio_estado_flow.dart';
import '../../../servicios/presentation/widgets/estado_traslado_ui.dart';

/// Acción de la tarjeta de inicio: deslizar al siguiente estado + "Ver detalle"
///
/// Usa el mismo [CambioEstadoFlow] que el detalle (GPS, hora real, cola
/// offline, confirmación obligatoria si el traslado es de otro día).
/// Si el estado no tiene siguiente paso, queda solo el botón para abrir el servicio.
///
/// [compacta]: deslizador de 48 px sin "Ver detalle" (la tarjeta ya abre el detalle).
/// [avisoAntes]: si no es null, se pide confirmación con ese texto antes del
/// cambio (p. ej. al saltarse el orden de la ruta compartida).
class HomeServicioAccion extends StatelessWidget {
  const HomeServicioAccion({
    super.key,
    required this.traslado,
    required this.onAbrir,
    this.compacta = false,
    this.avisoAntes,
  });

  final TrasladoEntity traslado;
  final VoidCallback onAbrir;
  final bool compacta;
  final String? Function(EstadoTraslado siguiente)? avisoAntes;

  Future<void> _cambiar(BuildContext context, EstadoTraslado siguiente) async {
    final String? aviso = avisoAntes?.call(siguiente);
    if (aviso != null) {
      final bool? seguir = await showProfessionalConfirmDialog(
        context,
        title: 'Fuera del orden de la ruta',
        message: aviso,
        confirmLabel: 'Continuar',
        cancelLabel: 'Cancelar',
        icon: Icons.alt_route,
        iconColor: AppColors.warning,
      );
      if (seguir != true || !context.mounted) return;
    }
    await CambioEstadoFlow.ejecutar(context, traslado: traslado, nuevoEstado: siguiente, pedirConfirmacion: false);
  }

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    final EstadoTraslado? siguiente = (estado?.estaEnCurso ?? false) ? estado!.siguiente : null;

    if (siguiente == null) {
      return compacta ? const SizedBox.shrink() : _BotonAbrir(onAbrir: onAbrir);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BlocBuilder<TrasladosBloc, TrasladosState>(
          buildWhen: (TrasladosState p, TrasladosState c) =>
              c is CambiandoEstadoTraslado || p is CambiandoEstadoTraslado,
          builder: (BuildContext context, TrasladosState state) {
            final bool cargando = state is CambiandoEstadoTraslado && state.idTraslado == traslado.id;
            return SlideToConfirm(
              label: siguiente.accion,
              icon: siguiente.icono,
              color: AppColors.success,
              loading: cargando,
              alto: compacta ? 48 : 64,
              onConfirm: () => _cambiar(context, siguiente),
            );
          },
        ),
        if (!compacta)
          TextButton(
            onPressed: onAbrir,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size.fromHeight(36),
              textStyle: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
            ),
            child: const Text('Ver detalle ›'),
          ),
      ],
    );
  }
}

/// Botón para abrir el servicio cuando no hay cambio de estado posible
class _BotonAbrir extends StatelessWidget {
  const _BotonAbrir({required this.onAbrir});

  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onAbrir,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
      ),
      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
      label: const Text('Ver servicio'),
    );
  }
}
