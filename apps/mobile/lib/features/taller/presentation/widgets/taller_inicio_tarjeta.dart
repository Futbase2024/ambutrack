import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../cubit/taller_ordenes_cubit.dart';
import '../utils/taller_formato.dart';

/// Sección "Taller" del Inicio: órdenes en curso, esperando repuestos y pendientes de confirmar.
///
/// Con [soloMias] cuenta solo las asignadas al usuario (y las sin asignar), como el modo Mecánico.
/// Con [usarCubitDelPadre] usa el [TallerOrdenesCubit] de la página en lugar de cargar otro.
class TallerInicioTarjeta extends StatelessWidget {
  const TallerInicioTarjeta({super.key, this.soloMias = false, this.usarCubitDelPadre = false});

  final bool soloMias;
  final bool usarCubitDelPadre;

  @override
  Widget build(BuildContext context) {
    if (usarCubitDelPadre) {
      return _Contenido(soloMias: soloMias);
    }
    return BlocProvider<TallerOrdenesCubit>(
      create: (_) => getIt<TallerOrdenesCubit>()..iniciar(usuarioId: usuarioTallerId(context), soloMias: soloMias),
      child: _Contenido(soloMias: soloMias),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.soloMias});

  final bool soloMias;

  Future<void> _abrir(BuildContext context, SegmentoOrdenes s) async {
    await context.push<void>(rutaListaOrdenesTaller(segmento: s, soloMias: soloMias));
    if (context.mounted) {
      await context.read<TallerOrdenesCubit>().cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final TallerOrdenesState state = context.watch<TallerOrdenesCubit>().state;
    if (state.carga == CargaJefatura.error) {
      return const SizedBox.shrink();
    }
    final bool listo = state.carga == CargaJefatura.listo;
    return JefaturaSeccion(
      titulo: soloMias ? 'Mis órdenes de taller' : 'Taller',
      icono: Icons.build_circle_rounded,
      accion: TextButton(onPressed: () => _abrir(context, SegmentoOrdenes.activas), child: const Text('Ver todas')),
      child: Row(
        children: <Widget>[
          for (final (SegmentoOrdenes s, String texto, Color color) in <(SegmentoOrdenes, String, Color)>[
            (SegmentoOrdenes.activas, 'En curso', AppColors.primary),
            (SegmentoOrdenes.repuestos, 'Repuestos', AppColors.warning),
            (SegmentoOrdenes.finalizadas, 'Por confirmar', AppColors.success),
          ]) ...<Widget>[
            if (s != SegmentoOrdenes.activas) const SizedBox(width: 8),
            Expanded(
              child: _Indicador(
                valor: listo ? '${state.contar(s)}' : '–',
                etiqueta: texto,
                color: color,
                onTap: () => _abrir(context, s),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador({required this.valor, required this.etiqueta, required this.color, required this.onTap});

  final String valor;
  final String etiqueta;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            children: <Widget>[
              Text(valor, style: AppTextStyles.headline.copyWith(color: color)),
              const SizedBox(height: 2),
              Text(
                etiqueta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
