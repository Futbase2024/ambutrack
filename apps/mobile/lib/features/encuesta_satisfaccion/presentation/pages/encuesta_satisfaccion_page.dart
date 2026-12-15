import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../cubit/encuesta_satisfaccion_cubit.dart';
import '../widgets/encuesta_selectores.dart';

/// Encuesta de satisfacción al final del traslado: la tripulación pregunta al paciente o acompañante.
///
/// Al guardar vuelve al detalle con `true`.
class EncuestaSatisfaccionPage extends StatefulWidget {
  const EncuestaSatisfaccionPage({super.key, required this.trasladoId, this.codigo});

  final String trasladoId;
  final String? codigo;

  @override
  State<EncuestaSatisfaccionPage> createState() => _EncuestaSatisfaccionPageState();
}

class _EncuestaSatisfaccionPageState extends State<EncuestaSatisfaccionPage> {
  late final EncuestaSatisfaccionCubit _cubit = EncuestaSatisfaccionCubit(getIt(), trasladoId: widget.trasladoId);
  final TextEditingController _comentario = TextEditingController();

  @override
  void dispose() {
    _comentario.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    final GuardadoEncuesta r = await _cubit.guardar(comentario: _comentario.text);
    await _resultado(r, titulo: '¡Gracias por la valoración!', mensaje: 'La encuesta se ha guardado.');
  }

  Future<void> _rechazar() async {
    final bool? ok = await showProfessionalConfirmDialog(
      context,
      title: 'No quiere responder',
      message: 'Se anotará que el paciente o acompañante no ha querido responder la encuesta.',
      confirmLabel: 'Anotar',
      cancelLabel: 'Cancelar',
      icon: Icons.do_not_disturb_on_outlined,
      iconColor: AppColors.warning,
    );
    if (ok != true || !mounted) {
      return;
    }
    final GuardadoEncuesta r = await _cubit.rechazar();
    await _resultado(r, titulo: 'Anotado', mensaje: 'Se ha registrado que no quiere responder.');
  }

  Future<void> _resultado(GuardadoEncuesta r, {required String titulo, required String mensaje}) async {
    if (!mounted) {
      return;
    }
    final String? error = r.error;
    if (error != null) {
      await showProfessionalResultDialog(
        context,
        title: 'No se pudo guardar',
        message: error,
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: titulo,
      message: mensaje,
      icon: Icons.check_circle_outline,
      iconColor: AppColors.success,
    );
    if (mounted) {
      context.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<EncuestaSatisfaccionCubit>.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            AppCabecera(titulo: 'Valorar el servicio', subtitulo: widget.codigo),
            Expanded(
              child: SafeArea(
                top: false,
                bottom: false,
                child: _Formulario(comentario: _comentario),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _BarraInferior(onGuardar: _guardar, onRechazar: _rechazar),
      ),
    );
  }
}

class _Formulario extends StatelessWidget {
  const _Formulario({required this.comentario});

  final TextEditingController comentario;

  @override
  Widget build(BuildContext context) {
    final EncuestaSatisfaccionCubit cubit = context.read<EncuestaSatisfaccionCubit>();
    return BlocBuilder<EncuestaSatisfaccionCubit, EncuestaSatisfaccionState>(
      builder: (BuildContext context, EncuestaSatisfaccionState state) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: <Widget>[
            EncuestaPregunta(
              titulo: '¿Quién responde?',
              child: RespondidaPorSelector(valor: state.respondidaPor, onChanged: cubit.fijarRespondidaPor),
            ),
            for (final AspectoEncuesta a in AspectoEncuesta.values)
              EncuestaPregunta(
                titulo: a.label,
                subtitulo: a.pregunta,
                child: PuntuacionEstrellas(valor: state.puntuacion(a), onChanged: (int v) => cubit.puntuar(a, v)),
              ),
            EncuestaPregunta(
              titulo: '¿Nos recomendaría?',
              subtitulo: 'De 0 a 10, ¿recomendaría este servicio a un familiar o amigo?',
              child: RecomendacionSelector(valor: state.recomendacion, onChanged: cubit.fijarRecomendacion),
            ),
            EncuestaPregunta(
              titulo: 'Comentario (opcional)',
              child: TextField(
                controller: comentario,
                maxLength: 1000,
                minLines: 2,
                maxLines: 5,
                textInputAction: TextInputAction.newline,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Lo que quiera añadir el paciente',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BarraInferior extends StatelessWidget {
  const _BarraInferior({required this.onGuardar, required this.onRechazar});

  final VoidCallback onGuardar;
  final VoidCallback onRechazar;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EncuestaSatisfaccionCubit, EncuestaSatisfaccionState>(
      builder: (BuildContext context, EncuestaSatisfaccionState state) {
        final bool ocupado = state.guardando;
        return DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surfaceCard,
            border: Border(top: BorderSide(color: AppColors.outline)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (!state.completa)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Faltan ${state.pendientes} pregunta(s)',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
                      ),
                    ),
                  ElevatedButton.icon(
                    onPressed: ocupado || !state.completa ? null : onGuardar,
                    icon: ocupado
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.check),
                    label: const Text('Guardar valoración'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: ocupado ? null : onRechazar,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.onSurfaceMuted,
                      minimumSize: const Size(0, 44),
                    ),
                    child: const Text('No quiere responder'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
