import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import 'jm_vehiculo_ficha.dart';

/// "Último checklist": fallos (faltas y daños) destacados en rojo o "todo correcto"
class JmChecklistFallos extends StatelessWidget {
  const JmChecklistFallos({super.key, required this.checklist});

  final ChecklistVehiculoEntity? checklist;

  @override
  Widget build(BuildContext context) {
    final ChecklistVehiculoEntity? c = checklist;
    final List<ItemChecklistEntity> fallos = c == null
        ? const <ItemChecklistEntity>[]
        : c.items
              .where(
                (ItemChecklistEntity i) => i.resultado == ResultadoItem.ausente || i.resultado == ResultadoItem.danado,
              )
              .toList();
    return JefaturaBloque(
      titulo: 'Último checklist',
      detalle: detalleUltimoChecklist(c),
      child: c == null
          ? const JefaturaTodoEnOrden('Este vehículo aún no tiene checklists.')
          : fallos.isEmpty
          ? const JefaturaTodoEnOrden('Todo correcto en el último checklist.')
          : Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
              ),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < fallos.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(height: 8),
                    _FilaFallo(item: fallos[i]),
                  ],
                ],
              ),
            ),
    );
  }
}

class _FilaFallo extends StatelessWidget {
  const _FilaFallo({required this.item});

  final ItemChecklistEntity item;

  @override
  Widget build(BuildContext context) {
    final bool falta = item.resultado == ResultadoItem.ausente;
    final String? obs = item.observaciones?.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          falta ? Icons.error_rounded : Icons.warning_rounded,
          size: 20,
          color: falta ? AppColors.emergency : AppColors.warning,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('${item.itemNombre} · ${falta ? 'Falta' : 'Dañado'}', style: JefaturaTexto.labelMd),
              if (obs != null && obs.isNotEmpty) Text(obs, style: JefaturaTexto.labelSm),
            ],
          ),
        ),
      ],
    );
  }
}

/// Mantenimientos completados: qué se hizo, cuándo, con cuántos km y cuánto costó
class JmHistorialMantenimientoSeccion extends StatelessWidget {
  const JmHistorialMantenimientoSeccion({super.key, required this.mantenimientos});

  final List<MantenimientoEntity> mantenimientos;

  @override
  Widget build(BuildContext context) {
    return JefaturaBloque(
      titulo: 'Historial de mantenimiento',
      child: mantenimientos.isEmpty
          ? const JefaturaTodoEnOrden('Sin mantenimientos registrados.')
          : JefaturaListaTarjeta(
              filas: <Widget>[for (final MantenimientoEntity m in mantenimientos) _FilaMantenimiento(mantenimiento: m)],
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
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(m.descripcion, style: JefaturaTexto.labelMd),
                Text(
                  '${DateFormat('d MMM yyyy', 'es').format(m.fecha)} · ${km.format(m.kmVehiculo.round())} km',
                  style: JefaturaTexto.labelSm,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(euros.format(m.costoTotal), style: JefaturaTexto.labelMd),
        ],
      ),
    );
  }
}
