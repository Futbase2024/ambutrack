import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../cubit/jm_planificar_cubit.dart';
import '../widgets/jm_agenda_dia.dart';
import '../widgets/jm_calendario_mes.dart';
import '../widgets/jm_programar_sheet.dart';

/// Planificar mantenimiento: calendario mensual con revisiones e ITV y botón "Programar"
class JmPlanificarPage extends StatelessWidget {
  const JmPlanificarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmPlanificarCubit>(
      create: (_) => getIt<JmPlanificarCubit>()..cargar(),
      child: const _JmPlanificarView(),
    );
  }
}

class _JmPlanificarView extends StatelessWidget {
  const _JmPlanificarView();

  @override
  Widget build(BuildContext context) {
    final JmPlanificarCubit cubit = context.read<JmPlanificarCubit>();
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          AppCabecera(
            titulo: 'Planificar mantenimiento',
            acciones: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilledButton(
                  onPressed: () => mostrarProgramarSheet(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Programar'),
                ),
              ),
            ],
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: BlocBuilder<JmPlanificarCubit, JmPlanificarState>(
                builder: (BuildContext context, JmPlanificarState state) => JefaturaCargaView(
                  carga: state.carga == CargaJefatura.cargando && state.citas.isNotEmpty
                      ? CargaJefatura.listo
                      : state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.refrescar,
                    color: AppColors.primary,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: <Widget>[
                        JmCalendarioMes(
                          mes: state.mes,
                          diaSeleccionado: state.dia,
                          citas: state.citas,
                          onDia: cubit.seleccionarDia,
                          onMes: cubit.moverMes,
                        ),
                        const SizedBox(height: 16),
                        JmAgendaDia(dia: state.dia, citas: state.citasDe(state.dia)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
