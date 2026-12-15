import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../routes/jt_rutas.dart';
import '../cubit/jt_incidencias_cubit.dart';
import '../widgets/jt_decision_sheet.dart';
import '../widgets/jt_incidencia_card.dart';

/// Incidencias de servicio sin resolver y decisión de coordinación
class JtIncidenciasPage extends StatelessWidget {
  const JtIncidenciasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JtIncidenciasCubit>(
      create: (_) => getIt<JtIncidenciasCubit>()..cargar(),
      child: const _JtIncidenciasView(),
    );
  }
}

class _JtIncidenciasView extends StatelessWidget {
  const _JtIncidenciasView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JtIncidenciasCubit, JtIncidenciasState>(
      builder: (BuildContext context, JtIncidenciasState state) {
        final JtIncidenciasCubit cubit = context.read<JtIncidenciasCubit>();
        return ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Incidencias',
                subtitulo: state.carga == CargaJefatura.listo
                    ? '${state.abiertas} abiertas · ${state.incidencias.length} sin resolver'
                    : null,
                mostrarAtras: false,
                acciones: const <Widget>[SelectorModoChip()],
              ),
              if (state.procesando) const LinearProgressIndicator(color: AppColors.primary),
              Expanded(
                child: JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Lista(state: state),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.state});

  final JtIncidenciasState state;

  @override
  Widget build(BuildContext context) {
    final List<IncidenciaTrasladoEntity> items = state.incidencias;
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const <Widget>[
          SizedBox(height: 48),
          AppEmptyState(icon: Icons.check_circle_outline_rounded, title: 'Sin incidencias pendientes'),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int i) => JtIncidenciaCard(
        incidencia: items[i],
        onDecidir: state.procesando ? null : () => _decidir(context, items[i]),
        onVerTraslado: () => context.push<void>(JtRutas.traslado(items[i].trasladoId)),
      ),
    );
  }
}

/// Resoluciones que cambian el traslado: se confirman antes de aplicarlas
const Set<ResolucionIncidenciaTraslado> _destructivas = <ResolucionIncidenciaTraslado>{
  ResolucionIncidenciaTraslado.desasignado,
  ResolucionIncidenciaTraslado.anulado,
  ResolucionIncidenciaTraslado.noRealizado,
};

Future<void> _decidir(BuildContext context, IncidenciaTrasladoEntity incidencia) async {
  final JtIncidenciasCubit cubit = context.read<JtIncidenciasCubit>();
  final JtDecision? d = await pedirDecision(context, incidencia: incidencia);
  if (d == null || !context.mounted) {
    return;
  }
  if (_destructivas.contains(d.resolucion)) {
    final bool? si = await showProfessionalConfirmDialog(
      context,
      title: '¿${d.resolucion.accion}?',
      message: d.incluirVuelta
          ? 'Se aplicará al traslado y también a su vuelta. El conductor recibirá el aviso.'
          : 'Se aplicará al traslado y el conductor recibirá el aviso.',
      confirmLabel: 'Confirmar',
      cancelLabel: 'Volver',
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.warning,
    );
    if (si != true || !context.mounted) {
      return;
    }
  }
  final String? error = await cubit.resolver(incidencia, d);
  if (!context.mounted) {
    return;
  }
  await showProfessionalResultDialog(
    context,
    title: error == null ? 'Decisión enviada' : 'No se ha podido enviar',
    message: error ?? 'Se ha aplicado "${d.resolucion.label}" y se ha avisado al conductor.',
    icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
    iconColor: error == null ? AppColors.success : AppColors.error,
  );
}
