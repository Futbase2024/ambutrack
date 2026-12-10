import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'jm_comunes.dart';

/// Elementos que faltaban o estaban dañados en el último checklist
class JmChecklistFallos extends StatelessWidget {
  const JmChecklistFallos({super.key, required this.checklist});

  final ChecklistVehiculoEntity checklist;

  @override
  Widget build(BuildContext context) {
    final List<ItemChecklistEntity> fallos = checklist.items
        .where((ItemChecklistEntity i) => i.resultado == ResultadoItem.ausente || i.resultado == ResultadoItem.danado)
        .toList();
    return JmSeccion(
      titulo: 'Fallos del último checklist',
      icono: Icons.fact_check_outlined,
      color: fallos.isEmpty ? AppColors.success : AppColors.error,
      child: fallos.isEmpty
          ? const JmVacio('Todo correcto en el último checklist.')
          : Column(children: <Widget>[for (final ItemChecklistEntity f in fallos) _FilaFallo(item: f)]),
    );
  }
}

class _FilaFallo extends StatelessWidget {
  const _FilaFallo({required this.item});

  final ItemChecklistEntity item;

  @override
  Widget build(BuildContext context) {
    final bool falta = item.resultado == ResultadoItem.ausente;
    final Color color = falta ? AppColors.error : AppColors.warning;
    final String? obs = item.observaciones;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(falta ? Icons.error_outline : Icons.warning_amber_rounded, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${item.itemNombre} · ${falta ? 'Falta' : 'Dañado'}',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface),
                ),
                if (obs != null && obs.trim().isNotEmpty)
                  Text(obs, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Resumen de la dotación (sin documentos) y los elementos con problemas
///
/// Con [onLinea], cada elemento con aviso abre sus lotes (reponer, devolver, baja).
class JmEquipamientoSeccion extends StatelessWidget {
  const JmEquipamientoSeccion({super.key, required this.dotacion, this.onLinea});

  final List<StockVehiculoEntity> dotacion;
  final ValueChanged<StockVehiculoEntity>? onLinea;

  static const Set<String> _problemas = <String>{'falta', 'caducado', 'proximo'};

  @override
  Widget build(BuildContext context) {
    final List<StockVehiculoEntity> equipo = dotacion
        .where((StockVehiculoEntity l) => !l.esDocumento && !l.excluido)
        .toList();
    final List<StockVehiculoEntity> conProblema = equipo
        .where((StockVehiculoEntity l) => _problemas.contains(l.estadoDotacion))
        .toList();
    return JmSeccion(
      titulo: 'Equipamiento asignado',
      icono: Icons.medical_services_outlined,
      child: equipo.isEmpty
          ? const JmVacio('El vehículo no tiene dotación registrada.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${equipo.length} elementos · '
                  '${conProblema.isEmpty ? 'todo en regla' : '${conProblema.length} con avisos'}',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
                ),
                const SizedBox(height: 8),
                for (final StockVehiculoEntity l in conProblema)
                  _FilaEquipo(linea: l, onTap: onLinea == null ? null : () => onLinea!(l)),
              ],
            ),
    );
  }
}

class _FilaEquipo extends StatelessWidget {
  const _FilaEquipo({required this.linea, this.onTap});

  final StockVehiculoEntity linea;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String estado = linea.estadoDotacion ?? '';
    final Color color = estado == 'proximo' ? AppColors.warning : AppColors.error;
    final String texto = switch (estado) {
      'falta' => 'Falta',
      'caducado' => 'Caducado',
      _ => 'Caduca pronto',
    };
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            Icon(Icons.circle, size: 8, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                linea.productoNombre ?? linea.nombreComercial ?? 'Elemento',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface),
              ),
            ),
            Text(texto, style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
            if (onTap != null) const Icon(Icons.chevron_right, size: 20, color: AppColors.onSurfaceMuted),
          ],
        ),
      ),
    );
  }
}

/// Mantenimientos completados: qué se hizo, cuándo, con cuántos km y cuánto costó
class JmHistorialMantenimientoSeccion extends StatelessWidget {
  const JmHistorialMantenimientoSeccion({super.key, required this.mantenimientos});

  final List<MantenimientoEntity> mantenimientos;

  static const int _maximo = 5;

  @override
  Widget build(BuildContext context) {
    return JmSeccion(
      titulo: 'Historial de mantenimiento',
      icono: Icons.history_rounded,
      child: mantenimientos.isEmpty
          ? const JmVacio('Sin mantenimientos registrados.')
          : Column(
              children: <Widget>[
                for (final MantenimientoEntity m in mantenimientos.take(_maximo))
                  _FilaMantenimiento(mantenimiento: m),
              ],
            ),
    );
  }
}

class _FilaMantenimiento extends StatelessWidget {
  const _FilaMantenimiento({required this.mantenimiento});

  final MantenimientoEntity mantenimiento;

  @override
  Widget build(BuildContext context) {
    final NumberFormat km = NumberFormat.decimalPattern('es');
    final NumberFormat euros = NumberFormat.currency(locale: 'es', symbol: '€');
    final MantenimientoEntity m = mantenimiento;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(m.descripcion, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
                Text(
                  '${DateFormat('d MMM yyyy', 'es').format(m.fecha)} · ${km.format(m.kmVehiculo.round())} km',
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          Text(euros.format(m.costoTotal), style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
