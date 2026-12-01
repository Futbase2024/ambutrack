import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Cabecera del histórico: contador, rango de fechas y accesos rápidos
class HistoricoHeader extends StatelessWidget {
  const HistoricoHeader({
    super.key,
    required this.total,
    required this.desde,
    required this.hasta,
    required this.onRango,
    required this.onRecargar,
  });

  final int total;
  final DateTime desde;
  final DateTime hasta;
  final void Function({DateTime? desde, DateTime? hasta}) onRango;
  final VoidCallback onRecargar;

  void _ultimosDias(int dias) {
    final DateTime ahora = DateTime.now();
    final DateTime hoy = DateTime(ahora.year, ahora.month, ahora.day);
    onRango(desde: hoy.subtract(Duration(days: dias)), hasta: hoy);
  }

  void _ultimoMes() {
    final DateTime ahora = DateTime.now();
    onRango(
      desde: DateTime(ahora.year, ahora.month - 1, ahora.day),
      hasta: DateTime(ahora.year, ahora.month, ahora.day),
    );
  }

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
      child: Column(
        children: <Widget>[
          _Titulo(total: total, onRecargar: onRecargar),
          const SizedBox(height: AppSizes.spacingMedium),
          const Divider(height: 1),
          const SizedBox(height: AppSizes.spacingMedium),
          Row(
            children: <Widget>[
              Expanded(child: _SelectorFecha(label: 'Desde', fecha: desde, onChanged: (DateTime f) => onRango(desde: f))),
              const SizedBox(width: 12),
              Expanded(child: _SelectorFecha(label: 'Hasta', fecha: hasta, onChanged: (DateTime f) => onRango(hasta: f))),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: AppSizes.spacingSmall,
            children: <Widget>[
              ActionChip(label: const Text('Últimos 7 días'), onPressed: () => _ultimosDias(7)),
              ActionChip(label: const Text('Últimos 30 días'), onPressed: () => _ultimosDias(30)),
              ActionChip(label: const Text('Último mes'), onPressed: _ultimoMes),
            ],
          ),
        ],
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.total, required this.onRecargar});

  final int total;
  final VoidCallback onRecargar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
          child: const Icon(Icons.history, color: AppColors.primary, size: 28),
        ),
        const SizedBox(width: AppSizes.spacingMedium),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('Histórico', style: AppTextStyles.headline),
              const SizedBox(height: AppSizes.spacingXSmall),
              Text('$total servicios encontrados', style: AppTextStyles.bodySmall),
            ],
          ),
        ),
        IconButton(onPressed: onRecargar, icon: const Icon(Icons.refresh), tooltip: 'Actualizar'),
      ],
    );
  }
}

class _SelectorFecha extends StatelessWidget {
  const _SelectorFecha({required this.label, required this.fecha, required this.onChanged});

  final String label;
  final DateTime fecha;
  final ValueChanged<DateTime> onChanged;

  Future<void> _elegir(BuildContext context) async {
    final DateTime? elegida = await showDatePicker(
      context: context,
      initialDate: fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('es', 'ES'),
    );
    if (elegida != null) onChanged(elegida);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _elegir(context),
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.gray300),
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
        child: Row(
          children: <Widget>[
            const Icon(Icons.calendar_today, size: 16, color: AppColors.gray600),
            const SizedBox(width: AppSizes.spacingSmall),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: AppTextStyles.overline),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('dd/MM/yyyy').format(fecha),
                    style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
