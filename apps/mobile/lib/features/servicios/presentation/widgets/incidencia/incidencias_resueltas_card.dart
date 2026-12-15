import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../cubit/incidencia_servicio_cubit.dart';
import '../detalle/detalle_seccion.dart';

/// Incidencias ya cerradas del traslado (solo lectura)
///
/// Qué reportó el conductor, cuándo, y qué decidió coordinación. Se ve tanto
/// en traslados en curso como en finalizados; sin incidencias no ocupa nada.
class IncidenciasResueltasCard extends StatelessWidget {
  const IncidenciasResueltasCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<IncidenciaServicioCubit, IncidenciaServicioState>(
      buildWhen: (IncidenciaServicioState p, IncidenciaServicioState c) => p.resueltas != c.resueltas,
      builder: (BuildContext context, IncidenciaServicioState state) {
        final List<IncidenciaTrasladoEntity> lista = state.resueltas;
        if (lista.isEmpty) return const SizedBox.shrink();
        return DetalleSeccion(
          icon: Icons.report_problem_outlined,
          titulo: lista.length == 1 ? 'Incidencia' : 'Incidencias (${lista.length})',
          color: AppColors.warning,
          child: Column(
            children: <Widget>[
              for (int i = 0; i < lista.length; i++) ...<Widget>[
                if (i > 0) const Divider(height: 24, color: AppColors.outline),
                _Incidencia(incidencia: lista[i]),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Incidencia extends StatelessWidget {
  const _Incidencia({required this.incidencia});

  final IncidenciaTrasladoEntity incidencia;

  static String _dos(int n) => n.toString().padLeft(2, '0');

  static String _hora(DateTime f) {
    final DateTime l = f.toLocal();
    return '${_dos(l.day)}/${_dos(l.month)} ${_dos(l.hour)}:${_dos(l.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final IncidenciaTrasladoEntity inc = incidencia;
    final String? nota = inc.notaConductor;
    final String? respuesta = inc.respuestaCoordinacion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(inc.mensaje, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface))),
            const SizedBox(width: AppSizes.spacingSmall),
            Text(_hora(inc.fechaReporte), style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          ],
        ),
        if (nota != null && nota.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Nota: $nota', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700)),
          ),
        if (inc.resolucion != null) ...<Widget>[
          const SizedBox(height: 8),
          _Resolucion(incidencia: inc),
        ],
        if (respuesta != null && respuesta.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Coordinación: "$respuesta"',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray800),
            ),
          ),
      ],
    );
  }
}

/// Badge con la decisión tomada + quién la tomó
class _Resolucion extends StatelessWidget {
  const _Resolucion({required this.incidencia});

  final IncidenciaTrasladoEntity incidencia;

  @override
  Widget build(BuildContext context) {
    final String? quien = incidencia.resueltaPorNombre;
    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Text(
            incidencia.resolucion!.label,
            style: AppTextStyles.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.w700),
          ),
        ),
        if (quien != null && quien.trim().isNotEmpty) ...<Widget>[
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(
            child: Text(
              quien,
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }
}
