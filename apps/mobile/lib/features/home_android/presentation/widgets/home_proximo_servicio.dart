import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/cronometro_arranque.dart';
import '../../../../core/widgets/loading/app_skeleton.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../servicios/presentation/bloc/traslados_bloc.dart';
import '../../../servicios/presentation/bloc/traslados_event.dart';
import '../../../servicios/presentation/bloc/traslados_state.dart';
import '../../../servicios/presentation/widgets/lista/servicios_filtro.dart';
import 'home_servicio_card.dart';

/// Todos los servicios activos del técnico (sin finalizados ni anulados), con la misma tarjeta
class HomeProximoServicio extends StatelessWidget {
  const HomeProximoServicio({super.key, required this.idConductor});

  final String idConductor;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TrasladosBloc>(
      // Carga + Realtime: asignaciones, desasignaciones y anulaciones se reflejan al instante
      create: (_) => getIt<TrasladosBloc>()..add(IniciarStreamEventos(idConductor)),
      child: BlocBuilder<TrasladosBloc, TrasladosState>(
        // Los estados transitorios (asignado, desasignado, avisos, cambiando estado)
        // no deben pintar el esqueleto: el deslizador gestiona su propia carga
        buildWhen: (_, TrasladosState c) => c is TrasladosLoaded || c is TrasladosLoading || c is TrasladosError,
        builder: (BuildContext context, TrasladosState state) {
          if (state is TrasladosLoaded) {
            CronometroArranque.marcaUnaVez('Inicio: próximo servicio pintado');
            final List<TrasladoEntity> pendientes = ServiciosFiltro.proximosParaInicio(state.traslados);
            if (pendientes.isEmpty) {
              return const _SinServicios();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < pendientes.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 12),
                  HomeServicioCard(
                    key: ValueKey<String>(pendientes[i].id),
                    traslado: pendientes[i],
                    numero: i + 1,
                    total: pendientes.length,
                  ),
                ],
              ],
            );
          }
          if (state is TrasladosError) {
            return const _SinServicios(mensaje: 'No se pudieron cargar los servicios');
          }
          return const _ServicioSkeleton();
        },
      ),
    );
  }
}

/// Estado sin servicios pendientes
class _SinServicios extends StatelessWidget {
  const _SinServicios({this.mensaje = 'No tienes servicios pendientes'});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      onTap: () => context.go('/servicios'),
      child: Row(
        children: <Widget>[
          const Icon(Icons.event_available_outlined, size: 24, color: AppColors.onSurfaceMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(mensaje, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
        ],
      ),
    );
  }
}

/// Esqueleto mientras se cargan los servicios
class _ServicioSkeleton extends StatelessWidget {
  const _ServicioSkeleton();

  @override
  Widget build(BuildContext context) {
    return const AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppSkeleton(width: 160, height: 18),
          SizedBox(height: 16),
          AppSkeleton(width: 90, height: 26),
          SizedBox(height: 14),
          AppSkeleton(width: 200, height: 20),
          SizedBox(height: 10),
          AppSkeleton(height: 14),
          SizedBox(height: 16),
          AppSkeleton(height: 64, radius: 10),
        ],
      ),
    );
  }
}
