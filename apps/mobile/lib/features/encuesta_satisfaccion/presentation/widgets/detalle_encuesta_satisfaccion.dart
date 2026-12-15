import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../servicios/presentation/widgets/detalle/detalle_seccion.dart';
import '../cubit/encuesta_traslado_cubit.dart';

/// Encuesta de satisfacción desde el detalle del traslado (solo traslados finalizados)
class DetalleEncuestaSatisfaccion extends StatelessWidget {
  const DetalleEncuestaSatisfaccion({super.key, required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    if (EstadoTraslado.fromValue(traslado.estado) != EstadoTraslado.finalizado) {
      return const SizedBox.shrink();
    }
    return BlocProvider<EncuestaTrasladoCubit>(
      key: ValueKey<String>('encuesta-${traslado.id}'),
      create: (_) => EncuestaTrasladoCubit(getIt(), trasladoId: traslado.id)..cargar(),
      child: DetalleSeccion(
        icon: Icons.sentiment_satisfied_alt_outlined,
        titulo: 'Satisfacción del paciente',
        child: _Contenido(traslado: traslado),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.traslado});

  final TrasladoEntity traslado;

  Future<void> _abrir(BuildContext context) async {
    final EncuestaTrasladoCubit cubit = context.read<EncuestaTrasladoCubit>();
    final bool? guardada = await context.push<bool>('/servicios/${traslado.id}/encuesta', extra: traslado);
    if (guardada == true) {
      await cubit.cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EncuestaTrasladoCubit, EncuestaTrasladoState>(
      builder: (BuildContext context, EncuestaTrasladoState state) {
        final EncuestaSatisfaccionEntity? encuesta = state.encuesta;
        if (state.cargando && encuesta == null) {
          return const Center(
            child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        if (encuesta != null) {
          return _Registrada(encuesta: encuesta);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              state.error
                  ? 'No se pudo comprobar si ya hay encuesta. Puedes intentarlo igualmente.'
                  : 'Pregunta al paciente o a su acompañante cómo ha ido el servicio.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => _abrir(context),
              icon: const Icon(Icons.star_outline_rounded),
              label: const Text('Valorar el servicio'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Registrada extends StatelessWidget {
  const _Registrada({required this.encuesta});

  final EncuestaSatisfaccionEntity encuesta;

  @override
  Widget build(BuildContext context) {
    final int? nota = encuesta.valoracionGlobal;
    final String detalle = encuesta.rechazada
        ? 'No quiso responder'
        : 'Valoración global: ${nota ?? '-'}/5 · Recomendación: ${encuesta.recomendacion ?? '-'}/10';
    return Row(
      children: <Widget>[
        Icon(
          encuesta.rechazada ? Icons.do_not_disturb_on_outlined : Icons.check_circle_outline,
          color: encuesta.rechazada ? AppColors.onSurfaceMuted : AppColors.success,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Encuesta registrada',
                style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w700),
              ),
              Text(detalle, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
            ],
          ),
        ),
      ],
    );
  }
}
