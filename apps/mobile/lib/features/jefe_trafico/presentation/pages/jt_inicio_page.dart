import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_cabecera_inicio.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../cubit/jt_inicio_cubit.dart';
import '../utils/jt_resumen_dia.dart';
import '../widgets/jt_inicio_secciones.dart';

/// Inicio del modo Tráfico: resumen del día
class JtInicioPage extends StatelessWidget {
  const JtInicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JtInicioCubit>(create: (_) => getIt<JtInicioCubit>()..cargar(), child: const _JtInicioView());
  }
}

class _JtInicioView extends StatelessWidget {
  const _JtInicioView();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          const JefaturaCabeceraInicio(acciones: <Widget>[SelectorModoChip()]),
          Expanded(
            child: BlocBuilder<JtInicioCubit, JtInicioState>(
              builder: (BuildContext context, JtInicioState state) {
                final JtInicioCubit cubit = context.read<JtInicioCubit>();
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

  final JtResumenDia? resumen;

  @override
  Widget build(BuildContext context) {
    final JtResumenDia? r = resumen;
    if (r == null) {
      return const SizedBox.shrink();
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        JtIndicadoresDia(resumen: r),
        const SizedBox(height: 8),
        JtIndicadoresOperativos(resumen: r),
        const SizedBox(height: 16),
        JtIncidenciasResumen(incidencias: r.incidencias),
        const SizedBox(height: 16),
        JtProximosSeccion(resumen: r),
      ],
    );
  }
}
