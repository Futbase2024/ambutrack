import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../notificaciones/presentation/widgets/incidencia/incidencia_datos.dart';
import '../cubit/jm_incidencia_detalle_cubit.dart';
import '../widgets/jm_incidencia_fotos.dart';
import '../widgets/jm_incidencia_gestion.dart';
import '../widgets/jm_linea_tiempo.dart';

/// Ficha a pantalla completa de una incidencia de vehículo
class JmIncidenciaDetallePage extends StatelessWidget {
  const JmIncidenciaDetallePage({super.key, required this.incidenciaId});

  final String incidenciaId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmIncidenciaDetalleCubit>(
      create: (_) => getIt<JmIncidenciaDetalleCubit>()..cargar(incidenciaId),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            const AppCabecera(titulo: 'Incidencia'),
            Expanded(
              child: SafeArea(
                top: false,
                child: BlocBuilder<JmIncidenciaDetalleCubit, JmIncidenciaDetalleState>(
                  builder: (BuildContext context, JmIncidenciaDetalleState state) => JefaturaCargaView(
                    carga: state.carga,
                    error: state.error,
                    onReintentar: () => context.read<JmIncidenciaDetalleCubit>().cargar(incidenciaId),
                    child: _Contenido(state: state),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state});

  final JmIncidenciaDetalleState state;

  /// La reportó el usuario actual (por usuario o por su ficha de personal)
  bool _esPropia(BuildContext context, IncidenciaVehiculoEntity i) {
    final AuthState auth = context.read<AuthBloc>().state;
    if (auth is! AuthAuthenticated) {
      return false;
    }
    return i.reportadoPor == auth.user.id || (auth.personal != null && i.reportadoPor == auth.personal!.id);
  }

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity? i = state.incidencia;
    if (i == null) {
      return const SizedBox.shrink();
    }
    final VehiculoEntity? v = state.vehiculo;
    final bool propia = _esPropia(context, i);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        IncidenciaDatos(incidencia: i, matricula: v == null ? null : etiquetaVehiculo(v)),
        if (state.fotos.isNotEmpty) ...<Widget>[const SizedBox(height: 8), JmIncidenciaFotos(urls: state.fotos)],
        const SizedBox(height: 16),
        JefaturaSeccion(
          titulo: 'Estado actual',
          icono: Icons.timeline_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              JmLineaTiempo(estadoActual: i.estado, historial: state.historial),
              const SizedBox(height: 16),
              JmIncidenciaAcciones(vehiculo: v, esPropia: propia),
            ],
          ),
        ),
        const SizedBox(height: 16),
        JefaturaSeccion(
          titulo: 'Solución aplicada',
          icono: Icons.build_rounded,
          color: AppColors.success,
          child: JmCierreCard(key: ValueKey<Object>(i), incidencia: i, esPropia: propia),
        ),
      ],
    );
  }
}
