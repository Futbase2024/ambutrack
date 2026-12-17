import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../its/routes/its_routes.dart';
import '../cubit/jm_flota_cubit.dart';

/// Buscador + chips de estado con contador
class JmFlotaFiltros extends StatelessWidget {
  const JmFlotaFiltros({super.key});

  @override
  Widget build(BuildContext context) {
    final JmFlotaCubit cubit = context.read<JmFlotaCubit>();
    final JmFlotaState state = context.watch<JmFlotaCubit>().state;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  onChanged: cubit.buscar,
                  textInputAction: TextInputAction.search,
                  style: AppTextStyles.body.copyWith(color: AppColors.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Buscar indicativo o matrícula...',
                    hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.onSurfaceMuted),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.outline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // ITS de la flota (no viene en Stitch; se conserva junto al buscador)
              IconButton.outlined(
                tooltip: 'ITS de la flota',
                onPressed: () => context.push<void>(rutaItsJefeMantenimiento),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.verified_outlined, color: AppColors.primary),
                style: IconButton.styleFrom(
                  side: const BorderSide(color: AppColors.outline),
                  backgroundColor: AppColors.surface,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final FiltroFlota f in FiltroFlota.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _ChipFiltro(
                      etiqueta: f.etiqueta,
                      cantidad: state.contar(f),
                      activo: f == state.filtro,
                      onTap: () => cubit.filtrar(f),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipFiltro extends StatelessWidget {
  const _ChipFiltro({required this.etiqueta, required this.cantidad, required this.activo, required this.onTap});

  final String etiqueta;
  final int cantidad;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color texto = activo ? Colors.white : AppColors.onSurface;
    return Material(
      color: activo ? AppColors.primary : AppColors.surfaceCard,
      shape: StadiumBorder(side: BorderSide(color: activo ? AppColors.primary : AppColors.outline)),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                etiqueta,
                style: AppTextStyles.bodySmall.copyWith(color: texto, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 6),
              Text(
                '$cantidad',
                style: AppTextStyles.bodySmall.copyWith(
                  color: activo ? Colors.white.withValues(alpha: 0.8) : AppColors.onSurfaceMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
