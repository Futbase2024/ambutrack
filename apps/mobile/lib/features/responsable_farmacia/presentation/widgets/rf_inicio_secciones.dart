import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../its/routes/its_routes.dart';
import '../../routes/responsable_farmacia_routes.dart';
import '../cubit/rf_inicio_cubit.dart';
import '../utils/rf_formato.dart';
import '../utils/rf_linea_stock.dart';

/// Rejilla 2×2: solicitudes pendientes, stock bajo o caducado, botellas bajas e ITS próximas
class RfIndicadoresInicio extends StatelessWidget {
  const RfIndicadoresInicio({super.key, required this.state, required this.pendientes});

  final RfInicioState state;

  /// Grupos de solicitudes pendientes
  final int pendientes;

  @override
  Widget build(BuildContext context) {
    final int stock = state.stockBajoOCaducado;
    final int botellas = state.botellasBajas.length;
    final int its = state.itsAvisos.length;
    return Column(
      children: <Widget>[
        _Fila(
          izquierda: JefaturaIndicador(
            valor: pendientes,
            etiqueta: 'Solicitudes pendientes',
            color: pendientes > 0 ? AppColors.warning : AppColors.success,
            onTap: () => context.go(rutaSolicitudesFarmacia),
          ),
          derecha: JefaturaIndicador(
            valor: stock,
            etiqueta: 'Stock bajo o caducado',
            color: stock > 0 ? AppColors.emergency : AppColors.success,
            resaltado: stock > 0,
            onTap: () => context.go(rutaAlmacenFarmacia),
          ),
        ),
        const SizedBox(height: 8),
        _Fila(
          izquierda: JefaturaIndicador(
            valor: botellas,
            etiqueta: 'Botellas O₂ bajo mínimo',
            color: botellas > 0 ? AppColors.warning : AppColors.success,
            bordeNeutro: true,
            onTap: () => context.go(rutaFlotaFarmacia),
          ),
          derecha: JefaturaIndicador(
            valor: its,
            etiqueta: 'ITS próximas (30 días)',
            color: AppColors.primary,
            bordeNeutro: true,
            onTap: () => context.push<void>(rutaItsFarmacia),
          ),
        ),
      ],
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.izquierda, required this.derecha});

  final Widget izquierda;
  final Widget derecha;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: izquierda),
          const SizedBox(width: 8),
          Expanded(child: derecha),
        ],
      ),
    );
  }
}

/// "Alertas de almacén": lotes caducados, que caducan pronto o con stock bajo
class RfAlertasAlmacenSeccion extends StatelessWidget {
  const RfAlertasAlmacenSeccion({super.key, required this.alertas});

  final List<RfLineaStock> alertas;

  static const int _maximo = 5;

  @override
  Widget build(BuildContext context) {
    return JefaturaBloque(
      titulo: 'Alertas de almacén',
      detalle: 'Lotes y stock',
      child: alertas.isEmpty
          ? const JefaturaTodoEnOrden('Nada caducado, a punto de caducar ni por debajo del mínimo.')
          : JefaturaListaTarjeta(
              filas: <Widget>[
                for (final RfLineaStock l in alertas.take(_maximo))
                  RfFilaAviso(
                    titulo: l.producto,
                    detalle: '${l.stock.tieneLote ? 'Lote ${l.stock.lote}' : 'Sin lote'} · '
                        '${rfUds(l.stock.cantidadActual.floor())}',
                    detalleMono: true,
                    badge: rfEstiloLinea(l),
                    onTap: () => context.go(rutaAlmacenFarmacia),
                  ),
              ],
            ),
    );
  }
}

/// Fila de las listas del Inicio: título, detalle y badge a la derecha
class RfFilaAviso extends StatelessWidget {
  const RfFilaAviso({
    super.key,
    required this.titulo,
    required this.detalle,
    required this.badge,
    this.tituloMono = false,
    this.detalleMono = false,
    this.onTap,
  });

  final String titulo;
  final String detalle;
  final AppBadgeEstilo badge;
  final bool tituloMono;
  final bool detalleMono;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tituloMono ? JefaturaTexto.monoMd : JefaturaTexto.labelLg,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detalle,
                    style: detalleMono
                        ? JefaturaTexto.monoMd.copyWith(color: AppColors.onSurfaceMuted)
                        : JefaturaTexto.labelSm,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppBadgeEstado(estilo: badge),
          ],
        ),
      ),
    );
  }
}
