import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_cabecera_inicio.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../its/presentation/widgets/its_inicio_tarjeta.dart';
import '../../../its/routes/its_routes.dart';
import '../../../responsable_farmacia/presentation/utils/rf_linea_stock.dart';
import '../../../taller/presentation/widgets/taller_inicio_tarjeta.dart';
import '../cubit/jm_inicio_cubit.dart';
import '../utils/jm_resumen_flota.dart';
import '../widgets/jm_boton_planificar.dart';
import '../widgets/jm_inicio_panel.dart';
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
          const JefaturaCabeceraInicio(
            etiqueta: 'Jefe de Mantenimiento',
            acciones: <Widget>[JmBotonPlanificar(), SelectorModoChip()],
          ),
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
                    child: _Contenido(resumen: state.resumen, material: state.material),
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
  const _Contenido({required this.resumen, required this.material});

  final JmResumenFlota? resumen;

  /// null si no se ha podido cargar (se oculta la sección)
  final List<RfLineaStock>? material;

  @override
  Widget build(BuildContext context) {
    final JmResumenFlota? r = resumen;
    if (r == null) {
      return const SizedBox.shrink();
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        JmIndicadoresFlota(resumen: r),
        const SizedBox(height: 16),
        JmUrgentesSeccion(urgentes: r.urgentes, total: r.totalUrgentes),
        const SizedBox(height: 16),
        const TallerInicioTarjeta(),
        const SizedBox(height: 16),
        JmVencimientosSeccion(vencimientos: r.vencimientos, total: r.totalVencimientos),
        if (material case final List<RfLineaStock> m) ...<Widget>[
          const SizedBox(height: 16),
          JmMaterialSeccion(lineas: m),
        ],
        const SizedBox(height: 16),
        const ItsInicioTarjeta(rutaIts: rutaItsJefeMantenimiento),
      ],
    );
  }
}
