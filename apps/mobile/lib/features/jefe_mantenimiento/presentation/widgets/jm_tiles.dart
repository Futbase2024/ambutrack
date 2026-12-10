import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../utils/jm_formato.dart';
import '../utils/jm_resumen_flota.dart';

/// Fila de una incidencia: vehículo, título, quién y cuándo, prioridad
class JmIncidenciaTile extends StatelessWidget {
  const JmIncidenciaTile({super.key, required this.item, required this.onTap, this.mostrarEstado = false});

  final JmIncidenciaConVehiculo item;
  final VoidCallback onTap;
  final bool mostrarEstado;

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity i = item.incidencia;
    final int fotos = i.fotosUrls?.length ?? 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(item.vehiculo, style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
                  const SizedBox(height: 2),
                  Text(i.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.body),
                  const SizedBox(height: 2),
                  Text(
                    '${i.reportadoPorNombre.toUpperCase()} · ${antiguedad(i.fechaReporte)}'
                    '${fotos > 0 ? ' · $fotos foto${fotos == 1 ? '' : 's'}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      AppBadgeEstado(estilo: estiloPrioridad(i.prioridad)),
                      if (mostrarEstado) AppBadgeEstado(estilo: estiloEstadoIncidencia(i.estado)),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
          ],
        ),
      ),
    );
  }
}

/// Fila de un vencimiento (alerta de mantenimiento con plazo)
class JmVencimientoTile extends StatelessWidget {
  const JmVencimientoTile({super.key, required this.alerta});

  final AlertaMantenimientoEntity alerta;

  @override
  Widget build(BuildContext context) {
    final Color color = alerta.dias < 0
        ? AppColors.error
        : alerta.dias <= 7
        ? AppColors.warning
        : AppColors.info;
    final double progreso = alerta.dias < 0 ? 1 : (1 - alerta.dias / 30).clamp(0.05, 1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${alerta.tipo.displayName} · ${alerta.vehiculoMatricula?.toUpperCase() ?? '—'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                alerta.diasTexto,
                style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progreso,
              minHeight: 6,
              color: color,
              backgroundColor: AppColors.surfaceSubtle,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila de material del almacén con su aviso (stock bajo o caducidad)
class JmMaterialTile extends StatelessWidget {
  const JmMaterialTile({super.key, required this.linea, this.accion});

  final JmLineaStock linea;
  final Widget? accion;

  static String _cantidad(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final StockEntity s = linea.stock;
    final int? dias = linea.diasCaducidad;
    final List<String> detalle = <String>[
      'Cantidad ${_cantidad(s.cantidadActual)}${s.cantidadMinima > 0 ? ' / mín. ${_cantidad(s.cantidadMinima)}' : ''}',
      if (s.tieneLote) 'Lote ${s.lote}',
      if (s.fechaCaducidad != null) 'Cad. ${DateFormat('dd/MM/yyyy').format(s.fechaCaducidad!)}',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(linea.producto, style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
                const SizedBox(height: 2),
                Text(detalle.join(' · '), style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                if (linea.stockBajo || (dias != null && dias <= 30)) ...<Widget>[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      if (linea.stockBajo) AppBadgeEstado(estilo: AppBadgeEstilo.aviso('Stock bajo')),
                      if (dias != null && dias < 0) AppBadgeEstado(estilo: AppBadgeEstilo.error('Caducado')),
                      if (dias != null && dias >= 0 && dias <= 30)
                        AppBadgeEstado(estilo: AppBadgeEstilo.aviso('Caduca en $dias d')),
                    ],
                  ),
                ],
              ],
            ),
          ),
          ?accion,
        ],
      ),
    );
  }
}

/// Fila de un vehículo de la flota
class JmVehiculoTile extends StatelessWidget {
  const JmVehiculoTile({super.key, required this.vehiculo, required this.abiertas, required this.onTap});

  final VehiculoEntity vehiculo;
  final int abiertas;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double? km = vehiculo.kmActual;
    final String detalle = <String>[
      if (vehiculo.tipoVehiculo.isNotEmpty) vehiculo.tipoVehiculo,
      if (km != null) '${NumberFormat.decimalPattern('es').format(km.round())} km',
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(etiquetaVehiculo(vehiculo), style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
                  if (detalle.isNotEmpty)
                    Text(detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      AppBadgeEstado(estilo: estiloEstadoVehiculo(vehiculo.estado)),
                      if (abiertas > 0)
                        AppBadgeEstado(estilo: AppBadgeEstilo.aviso('$abiertas incidencia${abiertas == 1 ? '' : 's'}')),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
          ],
        ),
      ),
    );
  }
}

/// Separador fino entre filas
class JmDivisor extends StatelessWidget {
  const JmDivisor({super.key});

  @override
  Widget build(BuildContext context) => const Divider(height: 1, color: AppColors.outline);
}
