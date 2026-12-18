import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/buttons/slide_to_confirm.dart';
import '../../../servicios/presentation/bloc/traslados_bloc.dart';
import '../../../servicios/presentation/bloc/traslados_state.dart';
import '../../../servicios/presentation/widgets/cambio_estado/cambio_estado_flow.dart';
import '../../../servicios/presentation/widgets/estado_traslado_ui.dart';

/// Acción de la tarjeta de inicio: deslizar al siguiente estado + "Ver detalle"
///
/// Usa el mismo [CambioEstadoFlow] que el detalle (GPS, hora real, cola
/// offline, confirmación obligatoria si el traslado es de otro día).
/// Si el estado no tiene siguiente paso, queda solo el botón para abrir el servicio.
class HomeServicioAccion extends StatelessWidget {
  const HomeServicioAccion({super.key, required this.traslado, required this.onAbrir, this.deslizable = true});

  final TrasladoEntity traslado;
  final VoidCallback onAbrir;

  /// `false` en los servicios de "A continuación": solo se puede abrir el
  /// detalle, para no avanzar por error un servicio que no toca
  final bool deslizable;

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    final EstadoTraslado? siguiente = (deslizable && (estado?.estaEnCurso ?? false)) ? estado!.siguiente : null;

    if (siguiente == null) {
      return _BotonAbrir(onAbrir: onAbrir);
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
              onConfirm: () async {
                await CambioEstadoFlow.ejecutar(
                  context,
                  traslado: traslado,
                  nuevoEstado: siguiente,
                  pedirConfirmacion: false,
                );
              },
            );
          },
        ),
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
