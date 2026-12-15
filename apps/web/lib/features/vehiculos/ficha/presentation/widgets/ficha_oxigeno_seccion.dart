import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final DateFormat _fechaHora = DateFormat('dd/MM/yyyy HH:mm');

/// Color del nivel: rojo si se pide reposición, ámbar por debajo de la mitad, verde si no
Color colorNivelOxigeno(BotellaOxigenoEntity b) {
  final int? nivel = b.nivelPct;
  if (nivel == null) {
    return AppColors.onSurfaceMuted;
  }
  if (nivel <= b.umbralBajoPct) {
    return AppColors.error;
  }
  if (nivel < b.umbralMedioPct) {
    return AppColors.warning;
  }
  return AppColors.success;
}

/// Niveles de oxígeno de las botellas del vehículo (lecturas que hace la tripulación desde el móvil)
class FichaOxigenoSeccion extends StatelessWidget {
  const FichaOxigenoSeccion({required this.botellas, super.key});

  final List<BotellaOxigenoEntity> botellas;

  @override
  Widget build(BuildContext context) {
    final int bajas = botellas.where((BotellaOxigenoEntity b) => !b.sinLectura && b.bajo).length;
    final int umbral = botellas.isEmpty ? BotellaOxigenoEntity.umbralBajo : botellas.first.umbralBajoPct;
    return FichaSeccion(
      title: 'Oxígeno',
      subtitle: 'Último nivel marcado desde la app móvil. '
          'Al $umbral % o menos se pide a farmacia automáticamente.',
      trailing: bajas > 0
          ? FichaEstadoPill(text: bajas == 1 ? '1 botella baja' : '$bajas botellas bajas', color: AppColors.error)
          : null,
      children: <Widget>[
        for (final BotellaOxigenoEntity b in botellas) BotellaOxigenoFila(botella: b),
      ],
    );
  }
}

/// Una botella: nombre, última lectura, barra de nivel y porcentaje
class BotellaOxigenoFila extends StatelessWidget {
  const BotellaOxigenoFila({required this.botella, super.key});

  final BotellaOxigenoEntity botella;

  @override
  Widget build(BuildContext context) {
    final BotellaOxigenoEntity b = botella;
    final Color color = colorNivelOxigeno(b);
    final DateTime? fecha = b.registradoAt;
    final String detalle = b.sinLectura
        ? 'Sin lecturas registradas'
        : 'Última: ${fecha == null ? '' : _fechaHora.format(fecha)}'
            '${b.registradoPorNombre == null ? '' : ' · ${b.registradoPorNombre}'}';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
      child: Row(
        children: <Widget>[
          Icon(Icons.propane_tank_outlined, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${b.productoNombre} · n.º ${b.posicion}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium,
                ),
                Text(
                  detalle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (b.nivelPct ?? 0) / 100,
                minHeight: 8,
                color: color,
                backgroundColor: AppColors.outline,
              ),
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              b.sinLectura ? '—' : '${b.nivelPct} %',
              textAlign: TextAlign.right,
              style: AppTypography.bodyMedium.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
