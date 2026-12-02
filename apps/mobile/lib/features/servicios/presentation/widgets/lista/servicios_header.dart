import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../bloc/traslados_bloc.dart';
import '../../bloc/traslados_event.dart';
import '../../bloc/traslados_state.dart';
import 'servicios_filtro.dart';

/// Cabecera de "Mis servicios" con el contador del día
class ServiciosHeader extends StatelessWidget {
  const ServiciosHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            ),
            child: const Icon(Icons.local_shipping, color: AppColors.primary, size: 28),
          ),
          const SizedBox(width: AppSizes.spacingMedium),
          const Expanded(child: _Contador()),
          IconButton(
            onPressed: () => context.read<TrasladosBloc>().add(const RefrescarTraslados()),
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
        ],
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrasladosBloc, TrasladosState>(
      buildWhen: (TrasladosState p, TrasladosState c) => c is TrasladosLoaded,
      builder: (BuildContext context, TrasladosState state) {
        final (int activos, int total) =
            state is TrasladosLoaded ? ServiciosFiltro.contadoresDeHoy(state.traslados) : (0, 0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('Mis Servicios', style: AppTextStyles.headline),
            const SizedBox(height: AppSizes.spacingXSmall),
            Text('Hoy: $activos activos de $total totales', style: AppTextStyles.bodySmall),
          ],
        );
      },
    );
  }
}
