import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/modo_app.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../responsable_farmacia/presentation/utils/rf_linea_stock.dart';
import '../../../responsable_farmacia/routes/responsable_farmacia_routes.dart';
import '../cubit/jm_flota_cubit.dart';
import '../utils/jm_resumen_flota.dart';

/// Indicadores de flota en rejilla 2×2: operativos, en taller, de baja e incidencias abiertas
class JmIndicadoresFlota extends StatelessWidget {
  const JmIndicadoresFlota({super.key, required this.resumen});

  final JmResumenFlota resumen;

  @override
  Widget build(BuildContext context) {
    void flota(FiltroFlota f) =>
        context.go('/jefe-mantenimiento/flota?estado=${f.name}&t=${DateTime.now().millisecondsSinceEpoch}');
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: JefaturaIndicador(
                valor: resumen.operativos,
                etiqueta: 'Operativos',
                color: AppColors.success,
                onTap: () => flota(FiltroFlota.operativo),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: JefaturaIndicador(
                valor: resumen.enTaller,
                etiqueta: 'En taller',
                color: AppColors.warning,
                onTap: () => flota(FiltroFlota.enTaller),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: JefaturaIndicador(
                valor: resumen.deBaja,
                etiqueta: 'De baja',
                color: AppColors.emergency,
                resaltado: resumen.deBaja > 0,
                onTap: () => flota(FiltroFlota.baja),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: JefaturaIndicador(
                valor: resumen.incidenciasAbiertas,
                etiqueta: 'Incidencias abiertas',
                color: AppColors.primary,
                bordeNeutro: true,
                onTap: () => context.go('/jefe-mantenimiento/incidencias'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Material": stock bajo y caducidades del almacén (consulta; la gestión está en Farmacia y Material)
class JmMaterialSeccion extends StatelessWidget {
  const JmMaterialSeccion({super.key, required this.lineas});

  final List<RfLineaStock> lineas;

  static const int _maximo = 4;

  @override
  Widget build(BuildContext context) {
    final bool farmacia = modosDisponiblesDe(context.watch<AuthBloc>().state).contains(ModoApp.responsableFarmacia);
    final VoidCallback? abrir = farmacia ? () => context.go(rutaAlmacenFarmacia) : null;
    final List<RfLineaStock> visibles = lineas.take(_maximo).toList();
    return JefaturaBloque(
      titulo: 'Material',
      detalle: 'Almacén',
      child: visibles.isEmpty
          ? const JefaturaTodoEnOrden('Sin stock bajo ni caducidades en los próximos 30 días.')
          : JefaturaListaTarjeta(
              filas: <Widget>[
                for (final RfLineaStock l in visibles) _FilaMaterial(linea: l, onTap: abrir),
                if (abrir != null)
                  _AbrirAlmacen(
                    texto: lineas.length > _maximo ? 'Ver los ${lineas.length} avisos en Almacén' : 'Abrir Almacén',
                    onTap: abrir,
                  ),
              ],
            ),
    );
  }
}

class _FilaMaterial extends StatelessWidget {
  const _FilaMaterial({required this.linea, this.onTap});

  final RfLineaStock linea;
  final VoidCallback? onTap;

  static String _cantidad(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    // Sin fecha de caducidad cuenta como "no caduca"
    final int dias = linea.diasCaducidad ?? 9999;
    final bool caduca = dias <= 30;
    final String? lote = linea.stock.tieneLote ? 'Lote ${linea.stock.lote}' : null;
    final String detalle = caduca
        ? <String>[?lote, if (dias < 0) 'Caducado' else 'Caduca en $dias ${dias == 1 ? 'día' : 'días'}'].join(' · ')
        : 'Quedan ${_cantidad(linea.stock.cantidadActual)} uds · Mín. ${_cantidad(linea.stock.cantidadMinima)}';
    final Color color = caduca ? AppColors.emergency : AppColors.warning;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            JefaturaIconoTintado(icono: caduca ? Icons.medication_outlined : Icons.inventory_2_outlined, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(linea.producto, maxLines: 1, overflow: TextOverflow.ellipsis, style: JefaturaTexto.labelLg),
                  Text(detalle, maxLines: 1, overflow: TextOverflow.ellipsis, style: JefaturaTexto.labelSm),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppBadgeEstado(
              estilo: caduca
                  ? AppBadgeEstilo.error(dias < 0 ? 'Caducado' : 'Caduca pronto')
                  : AppBadgeEstilo.aviso('Stock bajo'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AbrirAlmacen extends StatelessWidget {
  const _AbrirAlmacen({required this.texto, required this.onTap});

  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(texto, style: JefaturaTexto.labelMd.copyWith(color: AppColors.primary)),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
