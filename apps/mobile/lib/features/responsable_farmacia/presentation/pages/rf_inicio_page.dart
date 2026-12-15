import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_cabecera_inicio.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../its/presentation/widgets/its_inicio_tarjeta.dart';
import '../../../its/routes/its_routes.dart';
import '../cubit/rf_inicio_cubit.dart';
import '../widgets/rf_inicio_secciones.dart';

/// Inicio del modo Responsable de Farmacia y Material
class RfInicioPage extends StatelessWidget {
  const RfInicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RfInicioCubit>(create: (_) => getIt<RfInicioCubit>()..cargar(), child: const _RfInicioView());
  }
}

class _RfInicioView extends StatelessWidget {
  const _RfInicioView();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          const JefaturaCabeceraInicio(acciones: <Widget>[SelectorModoChip()]),
          Expanded(
            child: BlocBuilder<RfInicioCubit, RfInicioState>(
              builder: (BuildContext context, RfInicioState state) {
                final RfInicioCubit cubit = context.read<RfInicioCubit>();
                final bool hayDatos = state.carga == CargaJefatura.listo || state.lineas.isNotEmpty;
                return JefaturaCargaView(
                  carga: hayDatos ? CargaJefatura.listo : state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Contenido(state: state),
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
  const _Contenido({required this.state});

  final RfInicioState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        RfIndicadores(state: state),
        const SizedBox(height: 16),
        RfPendientesSeccion(pendientes: state.pendientes),
        const SizedBox(height: 16),
        RfMaterialAvisoSeccion(
          titulo: 'Caducidades próximas',
          icono: Icons.event_busy_rounded,
          color: AppColors.error,
          lineas: state.caducidades,
          vacio: 'Nada caduca en los próximos 30 días.',
        ),
        const SizedBox(height: 16),
        RfMaterialAvisoSeccion(
          titulo: 'Stock bajo',
          icono: Icons.trending_down_rounded,
          color: AppColors.warning,
          lineas: state.stockBajo,
          vacio: 'Ningún producto por debajo del mínimo.',
        ),
        const SizedBox(height: 16),
        const ItsInicioTarjeta(rutaIts: rutaItsFarmacia),
      ],
    );
  }
}
