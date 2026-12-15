import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../cubit/jt_traslado_detalle_cubit.dart';
import '../widgets/jt_detalle_secciones.dart';
import '../widgets/jt_recursos_traslado.dart';

/// Ficha a pantalla completa de un traslado (modo Tráfico)
class JtTrasladoDetallePage extends StatelessWidget {
  const JtTrasladoDetallePage({super.key, required this.trasladoId});

  final String trasladoId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JtTrasladoDetalleCubit>(
      create: (_) => getIt<JtTrasladoDetalleCubit>()..cargar(trasladoId),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            const AppCabecera(titulo: 'Traslado'),
            Expanded(
              child: SafeArea(
                top: false,
                child: BlocBuilder<JtTrasladoDetalleCubit, JtTrasladoDetalleState>(
                  builder: (BuildContext context, JtTrasladoDetalleState state) => JefaturaCargaView(
                    carga: state.carga,
                    error: state.error,
                    onReintentar: () => context.read<JtTrasladoDetalleCubit>().cargar(trasladoId),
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

  final JtTrasladoDetalleState state;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity? t = state.traslado;
    if (t == null) {
      return const SizedBox.shrink();
    }
    return Stack(
      children: <Widget>[
        RefreshIndicator(
          onRefresh: () => context.read<JtTrasladoDetalleCubit>().cargar(t.id),
          color: AppColors.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              JtDatosTraslado(traslado: t),
              const SizedBox(height: 16),
              JtRecursosTraslado(state: state),
              if (state.incidencias.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                JtIncidenciasTraslado(incidencias: state.incidencias),
              ],
              const SizedBox(height: 16),
              JtHistorialEstados(historial: state.historial),
            ],
          ),
        ),
        if (state.procesando) const LinearProgressIndicator(color: AppColors.primary),
      ],
    );
  }
}
