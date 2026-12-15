import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_bloc.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_state.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/calendario/calendario_cobertura_view.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_kpis.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_leyenda.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/disponibilidad/disponibilidad_matriz.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/disponibilidad/disponibilidad_paneles.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Vista Disponibilidad: matriz semanal franja/dotación × día,
/// candidatos para cubrir huecos y carga del personal
class DisponibilidadCoberturaView extends StatelessWidget {
  const DisponibilidadCoberturaView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoberturaBloc, CoberturaState>(
      builder: (BuildContext context, CoberturaState state) {
        final CoberturaPeriodo? periodo = state.periodo;
        if (periodo == null) {
          return CoberturaEstadoVacio(state: state);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CoberturaKpis(periodo: periodo, etiquetaDias: 'de la semana'),
            const SizedBox(height: AppSizes.spacingMedium),
            Row(
              children: <Widget>[
                if (state.recargando)
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                const Spacer(),
                const Flexible(flex: 3, child: CoberturaLeyenda()),
              ],
            ),
            const SizedBox(height: AppSizes.spacingSmall),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: DisponibilidadMatriz(periodo: periodo, state: state)),
                  const SizedBox(width: AppSizes.spacingMedium),
                  SizedBox(
                    width: 380,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(flex: 3, child: DisponibilidadCandidatosPanel(state: state, periodo: periodo)),
                        const SizedBox(height: AppSizes.spacingMedium),
                        Expanded(flex: 2, child: DisponibilidadCargaPanel(periodo: periodo)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
