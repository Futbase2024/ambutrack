import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/data/repositories/incidencias_servicio_repository_impl.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/cubit/incidencias_servicio_cubit.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/gestionar_incidencia_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_servicio_formato.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Aviso en Planificar Servicios con las incidencias de conductores sin resolver
///
/// Autónomo (su propio cubit en tiempo real): no se pinta si no hay ninguna.
class IncidenciasPendientesBanner extends StatelessWidget {
  const IncidenciasPendientesBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<IncidenciasServicioCubit>(
      create: (_) => IncidenciasServicioCubit(IncidenciasServicioRepositoryImpl())..iniciar(conResueltas: false),
      child: BlocBuilder<IncidenciasServicioCubit, IncidenciasServicioState>(
        builder: (BuildContext context, IncidenciasServicioState state) {
          if (state.pendientes.isEmpty) {
            return const SizedBox.shrink();
          }
          return _Banner(pendientes: state.pendientes, cubit: context.read<IncidenciasServicioCubit>());
        },
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.pendientes, required this.cubit});

  static const int _maxVisibles = 3;

  final List<IncidenciaTrasladoEntity> pendientes;
  final IncidenciasServicioCubit cubit;

  @override
  Widget build(BuildContext context) {
    final int n = pendientes.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  n == 1 ? '1 incidencia de conductor sin resolver' : '$n incidencias de conductor sin resolver',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.gray900, fontSize: 13),
                ),
                for (final IncidenciaTrasladoEntity i in pendientes.take(_maxVisibles))
                  InkWell(
                    onTap: () => showGestionarIncidenciaDialog(context: context, incidencia: i, cubit: cubit),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '${IncidenciaServicioFormato.hora(i.fechaReporte)} · '
                        '${i.traslado?.matriculaVehiculo ?? ''} · '
                        '${IncidenciaServicioFormato.resumenTraslado(i.traslado)} — "${i.mensaje}"'
                        '${i.estado == EstadoIncidenciaTraslado.atendida ? ' (atendida)' : ''}',
                        style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => context.go('/servicios/planificar/incidencias'),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Ver todas'),
          ),
        ],
      ),
    );
  }
}
