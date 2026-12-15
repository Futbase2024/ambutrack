import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_cabecera_inicio.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../its/presentation/widgets/its_inicio_tarjeta.dart';
import '../../../its/routes/its_routes.dart';
import '../cubit/jm_inicio_cubit.dart';
import '../utils/jm_resumen_flota.dart';
import '../widgets/jm_boton_planificar.dart';
import '../widgets/jm_inicio_secciones.dart';

/// Inicio del modo Jefe de Mantenimiento
class JmInicioPage extends StatelessWidget {
  const JmInicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmInicioCubit>(create: (_) => getIt<JmInicioCubit>()..cargar(), child: const _JmInicioView());
  }
}

class _JmInicioView extends StatelessWidget {
  const _JmInicioView();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          const JefaturaCabeceraInicio(acciones: <Widget>[JmBotonPlanificar(), SelectorModoChip()]),
          Expanded(
            child: BlocBuilder<JmInicioCubit, JmInicioState>(
              builder: (BuildContext context, JmInicioState state) {
                final JmInicioCubit cubit = context.read<JmInicioCubit>();
                return JefaturaCargaView(
                  carga: state.resumen != null ? CargaJefatura.listo : state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Contenido(resumen: state.resumen),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.resumen});

  final JmResumenFlota? resumen;

  @override
  Widget build(BuildContext context) {
    final JmResumenFlota? r = resumen;
    if (r == null) {
      return const SizedBox.shrink();
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        JmIndicadores(resumen: r),
        const SizedBox(height: 16),
        JmUrgentesSeccion(urgentes: r.urgentes),
        const SizedBox(height: 16),
        JmVencimientosSeccion(vencimientos: r.vencimientos),
        const SizedBox(height: 16),
        const ItsInicioTarjeta(rutaIts: rutaItsJefeMantenimiento),
      ],
    );
  }
}
