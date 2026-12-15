import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/buttons/slide_to_confirm.dart';
import '../../bloc/traslados_bloc.dart';
import '../../bloc/traslados_state.dart';
import '../aviso_traslado_otro_dia.dart';
import '../cambio_estado/cambio_estado_flow.dart';
import '../estado_traslado_ui.dart';
import '../incidencia/boton_reportar_incidencia.dart';
import '../lista/servicios_filtro.dart';

/// Barra inferior fija con la ÚNICA acción válida: el siguiente estado
///
/// "Deslizar para confirmar" (verde, diseño Stitch) sustituye al diálogo de
/// confirmación: evita cambios de estado por un toque accidental en ruta.
class DetalleAccionInferior extends StatelessWidget {
  const DetalleAccionInferior({super.key, required this.traslado, this.paciente});

  final TrasladoEntity traslado;

  /// Para llamar al paciente desde el panel de incidencia
  final PacienteEntity? paciente;

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    final EstadoTraslado? siguiente = (estado?.estaEnCurso ?? false) ? estado!.siguiente : null;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.paddingMedium, 12, AppSizes.paddingMedium, 8),
          child: siguiente == null
              ? _SinAcciones(estado: estado)
              : BlocBuilder<TrasladosBloc, TrasladosState>(
                  buildWhen: (TrasladosState p, TrasladosState c) =>
                      c is CambiandoEstadoTraslado || p is CambiandoEstadoTraslado,
                  builder: (BuildContext context, TrasladosState state) {
                    final bool cargando = state is CambiandoEstadoTraslado && state.idTraslado == traslado.id;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (!ServiciosFiltro.esDeHoy(traslado)) ...<Widget>[
                          AvisoTrasladoOtroDia(traslado: traslado),
                          const SizedBox(height: 10),
                        ],
                        SlideToConfirm(
                          label: siguiente.accion,
                          icon: siguiente.icono,
                          color: AppColors.success,
                          loading: cargando,
                          onConfirm: () => CambioEstadoFlow.ejecutar(
                            context,
                            traslado: traslado,
                            nuevoEstado: siguiente,
                            pedirConfirmacion: false,
                          ),
                        ),
                        BotonReportarIncidencia(traslado: traslado, paciente: paciente),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _SinAcciones extends StatelessWidget {
  const _SinAcciones({required this.estado});

  final EstadoTraslado? estado;

  @override
  Widget build(BuildContext context) {
    final bool finalizado = estado == EstadoTraslado.finalizado;
    final Color color = finalizado ? AppColors.success : AppColors.gray600;
    return Row(
      children: <Widget>[
        Icon(estado?.icono ?? Icons.info_outline, color: color, size: 32),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(finalizado ? 'Traslado finalizado' : (estado?.label ?? 'Sin acciones'), style: AppTextStyles.subtitle),
              Text(
                finalizado ? 'Este traslado ha sido completado' : 'No hay acciones disponibles en este estado',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
