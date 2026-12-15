import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_dropdown.dart';
import 'package:ambutrack_web/core/widgets/gestion_frame/gestion_frame.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_bloc.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_event.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_state.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/calendario/calendario_dia_panel.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/calendario/calendario_grid.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_kpis.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_leyenda.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Vista Calendario: mapa de calor mensual de cobertura con detalle por día
class CalendarioCoberturaView extends StatelessWidget {
  const CalendarioCoberturaView({required this.mes, super.key});

  /// Cualquier fecha del mes a mostrar
  final DateTime mes;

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
            CoberturaKpis(periodo: periodo, etiquetaDias: 'del mes'),
            const SizedBox(height: AppSizes.spacingMedium),
            _CalendarioToolbar(state: state, periodo: periodo),
            const SizedBox(height: AppSizes.spacingSmall),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: CalendarioGrid(mes: mes, state: state, periodo: periodo)),
                  const SizedBox(width: AppSizes.spacingMedium),
                  SizedBox(
                    width: 380,
                    child: state.diaSeleccionado == null
                        ? const _PanelSinSeleccion()
                        : CalendarioDiaPanel(dia: state.diaSeleccionado!, periodo: periodo),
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

/// Carga inicial o error sin datos previos
class CoberturaEstadoVacio extends StatelessWidget {
  const CoberturaEstadoVacio({required this.state, super.key});

  final CoberturaState state;

  @override
  Widget build(BuildContext context) {
    if (state.status == CoberturaStatus.error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, color: AppColors.error, size: AppSizes.iconMassive),
            const SizedBox(height: AppSizes.spacing),
            const Text(
              'No se pudo calcular la cobertura',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900),
            ),
            const SizedBox(height: AppSizes.spacingSmall),
            Text(state.error ?? '', style: const TextStyle(color: AppColors.gray600)),
          ],
        ),
      );
    }
    return const Center(child: AppLoadingIndicator(message: 'Calculando cobertura...'));
  }
}

class _CalendarioToolbar extends StatelessWidget {
  const _CalendarioToolbar({required this.state, required this.periodo});

  final CoberturaState state;
  final CoberturaPeriodo periodo;

  @override
  Widget build(BuildContext context) {
    final CoberturaBloc bloc = context.read<CoberturaBloc>();
    return Row(
      children: <Widget>[
        const Text('Ver:', style: TextStyle(fontSize: 13, color: AppColors.gray600)),
        const SizedBox(width: AppSizes.spacingSmall),
        GestionSegmentedSelector<ModoCobertura>(
          selected: state.modo,
          options: <GestionSegmentOption<ModoCobertura>>[
            for (final ModoCobertura m in ModoCobertura.values)
              GestionSegmentOption<ModoCobertura>(value: m, label: m.etiqueta),
          ],
          onChanged: (ModoCobertura m) => bloc.add(CoberturaModoCambiado(m)),
        ),
        const SizedBox(width: AppSizes.spacingMedium),
        SizedBox(
          width: 260,
          child: AppDropdown<String>(
            value: state.dotacionVista,
            hint: 'Todas las dotaciones',
            prefixIcon: Icons.groups_outlined,
            items: <AppDropdownItem<String>>[
              for (final DotacionEntity d in periodo.dotaciones)
                AppDropdownItem<String>(value: d.id, label: d.nombre),
            ],
            onChanged: (String? id) => bloc.add(CoberturaDotacionVistaCambiada(id)),
          ),
        ),
        if (state.recargando) ...<Widget>[
          const SizedBox(width: AppSizes.spacingMedium),
          const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        ],
        const Spacer(),
        const Flexible(flex: 3, child: CoberturaLeyenda()),
      ],
    );
  }
}

class _PanelSinSeleccion extends StatelessWidget {
  const _PanelSinSeleccion();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingXl),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: AppColors.gray200),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(Icons.touch_app_outlined, size: AppSizes.iconXl, color: AppColors.gray400),
          SizedBox(height: AppSizes.spacingMedium),
          Text(
            'Selecciona un día',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.gray700),
          ),
          SizedBox(height: AppSizes.spacingXs),
          Text(
            'Verás la cobertura por franja y dotación, los huecos y quién está ausente.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.gray500, height: 1.4),
          ),
        ],
      ),
    );
  }
}
