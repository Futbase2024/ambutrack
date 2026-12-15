import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/states/states.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/services/calendario_laboral.dart';
import 'tramite_item.dart';

/// Lista de trámites con estados de carga, error y vacío
class TramitesLista extends StatelessWidget {
  const TramitesLista({
    super.key,
    required this.items,
    required this.calendario,
    required this.onRefresh,
    required this.textoVacio,
    this.cargando = false,
    this.error,
  });

  final List<TramiteItem> items;
  final CalendarioLaboral calendario;
  final Future<void> Function() onRefresh;
  final String textoVacio;
  final bool cargando;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final String? e = error;
    if (cargando) return const AppListSkeleton();
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: e != null
          ? AppErrorState(title: 'No se pudieron cargar tus trámites', message: e, onRetry: onRefresh)
          : items.isEmpty
          ? AppEmptyState(icon: Icons.inbox_outlined, title: 'Sin solicitudes', message: textoVacio)
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int i) =>
                  TramiteTarjeta(item: items[i], calendario: calendario, onAnulada: onRefresh),
            ),
    );
  }
}

/// Tarjeta de un trámite: tipo, periodo y estado arriba; duración abajo
class TramiteTarjeta extends StatelessWidget {
  const TramiteTarjeta({super.key, required this.item, required this.calendario, this.onAnulada});

  final TramiteItem item;
  final CalendarioLaboral calendario;

  /// Se llama al volver del detalle si se anuló la solicitud (recargar la lista)
  final Future<void> Function()? onAnulada;

  Future<void> _abrir(BuildContext context) async {
    final bool? anulada = await item.abrir(context);
    if (anulada ?? false) await onAnulada?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      onTap: () => _abrir(context),
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _IconoTipo(icono: item.icono, color: item.color),
                const SizedBox(width: 12),
                Expanded(child: _Titulo(item: item)),
                const SizedBox(width: 8),
                AppBadgeEstado(estilo: item.badge),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.outline),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    item.duracion(calendario),
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconoTipo extends StatelessWidget {
  const _IconoTipo({required this.icono, required this.color});

  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
      child: Icon(icono, size: 20, color: color),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.item});

  final TramiteItem item;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          item.titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: 2),
        Text(
          TramiteItem.periodo(item.inicio, item.fin),
          style: AppTextStyles.caption.copyWith(
            color: AppColors.onSurfaceMuted,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
