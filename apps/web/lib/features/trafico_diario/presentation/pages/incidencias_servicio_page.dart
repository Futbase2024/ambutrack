import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/gestion_frame/gestion_frame.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/trafico_diario/data/repositories/incidencias_servicio_repository_impl.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/cubit/incidencias_servicio_cubit.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/gestionar_incidencia_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_servicio_card.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/motivos_incidencia_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Bandeja de incidencias de servicio reportadas por los conductores
class IncidenciasServicioPage extends StatelessWidget {
  const IncidenciasServicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocProvider<IncidenciasServicioCubit>(
        create: (_) => IncidenciasServicioCubit(IncidenciasServicioRepositoryImpl())..iniciar(),
        child: const Scaffold(backgroundColor: AppColors.backgroundLight, body: _IncidenciasServicioView()),
      ),
    );
  }
}

class _IncidenciasServicioView extends StatelessWidget {
  const _IncidenciasServicioView();

  @override
  Widget build(BuildContext context) {
    final IncidenciasServicioCubit cubit = context.read<IncidenciasServicioCubit>();
    return BlocBuilder<IncidenciasServicioCubit, IncidenciasServicioState>(
      builder: (BuildContext context, IncidenciasServicioState state) {
        return GestionFrame(
          toolbar: GestionToolbar(
            title: 'Incidencias de servicio',
            icon: Icons.warning_amber_rounded,
            groups: <List<GestionToolbarAction>>[
              <GestionToolbarAction>[
                GestionToolbarAction(
                  icon: Icons.list_alt,
                  label: 'Mensajes predefinidos',
                  tooltip: 'Mensajes que puede elegir el conductor al reportar',
                  onPressed: () => showMotivosIncidenciaDialog(context: context, repository: cubit.repository),
                ),
                GestionToolbarAction(
                  icon: Icons.refresh,
                  label: 'Actualizar',
                  tooltip: 'Recargar las incidencias',
                  onPressed: cubit.recargar,
                ),
              ],
            ],
          ),
          statusBar: GestionStatusBar(
            items: <String>[
              '${state.pendientes.length} pendientes',
              '${state.resueltasHoy.length} resueltas hoy',
            ],
          ),
          content: _Contenido(state: state, cubit: cubit),
        );
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state, required this.cubit});

  final IncidenciasServicioState state;
  final IncidenciasServicioCubit cubit;

  @override
  Widget build(BuildContext context) {
    if (state.cargando && state.pendientes.isEmpty) {
      return const Center(child: AppLoadingIndicator());
    }
    if (state.error != null && state.pendientes.isEmpty) {
      return Center(child: Text(state.error!, style: GoogleFonts.inter(color: AppColors.error)));
    }
    return ListView(
      padding: const EdgeInsets.all(AppSizes.padding),
      children: <Widget>[
        _Titulo(texto: 'Pendientes (${state.pendientes.length})', color: AppColors.error),
        if (state.pendientes.isEmpty)
          const _Vacio(texto: 'No hay incidencias pendientes. Los avisos de los conductores aparecerán aquí.'),
        for (final IncidenciaTrasladoEntity i in state.pendientes)
          IncidenciaServicioCard(
            incidencia: i,
            onGestionar: () => showGestionarIncidenciaDialog(context: context, incidencia: i, cubit: cubit),
          ),
        const SizedBox(height: AppSizes.spacingXl),
        _Titulo(texto: 'Resueltas hoy (${state.resueltasHoy.length})', color: AppColors.success),
        if (state.resueltasHoy.isEmpty) const _Vacio(texto: 'Ninguna incidencia resuelta hoy.'),
        for (final IncidenciaTrasladoEntity i in state.resueltasHoy) IncidenciaServicioCard(incidencia: i),
      ],
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingMedium),
      child: Text(texto, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class _Vacio extends StatelessWidget {
  const _Vacio({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacing),
      child: Text(texto, style: GoogleFonts.inter(color: AppColors.gray500)),
    );
  }
}
