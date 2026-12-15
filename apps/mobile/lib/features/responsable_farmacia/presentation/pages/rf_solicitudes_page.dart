import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../cubit/rf_solicitudes_cubit.dart';
import '../widgets/rf_solicitudes_seccion.dart';

/// Bandeja de solicitudes de reposición de los vehículos: servir (FEFO) o rechazar
class RfSolicitudesPage extends StatelessWidget {
  const RfSolicitudesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RfSolicitudesCubit>(
      create: (_) => getIt<RfSolicitudesCubit>()..cargar(),
      child: const _RfSolicitudesView(),
    );
  }
}

class _RfSolicitudesView extends StatelessWidget {
  const _RfSolicitudesView();

  @override
  Widget build(BuildContext context) {
    final int pendientes = context.select((RfSolicitudesCubit c) => c.state.pendientes.length);
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          AppCabecera(
            titulo: 'Solicitudes',
            subtitulo: pendientes == 0 ? null : '$pendientes pendiente${pendientes == 1 ? '' : 's'}',
            mostrarAtras: false,
            acciones: const <Widget>[SelectorModoChip()],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: context.read<RfSolicitudesCubit>().cargar,
              color: AppColors.primary,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: const <Widget>[RfSolicitudesSeccion()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
