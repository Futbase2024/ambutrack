import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'equipamiento_linea_tile.dart';
import 'estado_dotacion.dart';

/// Bloque plegable de una sección (o del grupo "Requieren atención")
class EquipamientoSeccionCard extends StatefulWidget {
  const EquipamientoSeccionCard({
    required this.titulo,
    required this.lineas,
    required this.onTapLinea,
    this.destacado = false,
    this.inicialmenteAbierta = false,
    super.key,
  });

  final String titulo;
  final List<StockVehiculoEntity> lineas;
  final ValueChanged<StockVehiculoEntity> onTapLinea;

  /// Grupo de urgentes: borde e icono en ámbar
  final bool destacado;
  final bool inicialmenteAbierta;

  @override
  State<EquipamientoSeccionCard> createState() => _EquipamientoSeccionCardState();
}

class _EquipamientoSeccionCardState extends State<EquipamientoSeccionCard> {
  late bool _abierta = widget.inicialmenteAbierta;

  @override
  Widget build(BuildContext context) {
    final List<StockVehiculoEntity> lineas = widget.lineas;
    return AppTarjeta(
      padding: EdgeInsets.zero,
      colorBorde: widget.destacado ? AppColors.warning : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _CabeceraSeccion(
            titulo: widget.titulo,
            lineas: lineas,
            destacado: widget.destacado,
            abierta: _abierta,
            onTap: () => setState(() => _abierta = !_abierta),
          ),
          if (_abierta)
            for (final StockVehiculoEntity l in lineas) ...<Widget>[
              const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: AppColors.outline),
              EquipamientoLineaTile(linea: l, onTap: () => widget.onTapLinea(l)),
            ],
        ],
      ),
    );
  }
}

/// Fila pulsable: icono de la sección, título, recuento y chevron
class _CabeceraSeccion extends StatelessWidget {
  const _CabeceraSeccion({
    required this.titulo,
    required this.lineas,
    required this.destacado,
    required this.abierta,
    required this.onTap,
  });

  final String titulo;
  final List<StockVehiculoEntity> lineas;
  final bool destacado;
  final bool abierta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final int ok = lineas.where((StockVehiculoEntity l) => EstadoDotacion.of(l).correcto).length;
    final ({IconData icono, Color color}) visual =
        destacado ? (icono: Icons.priority_high_rounded, color: AppColors.warning) : iconoSeccion(titulo);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              Icon(visual.icono, size: 20, color: visual.color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(titulo, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
              ),
              Text(
                destacado ? '${lineas.length}' : '$ok/${lineas.length}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.onSurfaceMuted,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Icon(abierta ? Icons.expand_less : Icons.expand_more, size: 20, color: AppColors.onSurfaceMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icono y color de la sección según su nombre (como en el diseño Stitch)
({IconData icono, Color color}) iconoSeccion(String seccion) {
  final String s = seccion.toLowerCase();
  if (s.contains('electro') || s.contains('monitor') || s.contains('desfibril')) {
    return (icono: Icons.monitor_heart_outlined, color: AppColors.primary);
  }
  if (s.contains('inmovil')) return (icono: Icons.accessibility_new, color: AppColors.secondary);
  if (s.contains('oxig') || s.contains('respira') || s.contains('vía aérea') || s.contains('via aerea')) {
    return (icono: Icons.air, color: AppColors.info);
  }
  if (s.contains('cura')) return (icono: Icons.healing, color: AppColors.warning);
  if (s.contains('document')) return (icono: Icons.description_outlined, color: AppColors.primary);
  if (s.contains('medica') || s.contains('fármaco') || s.contains('farmaco')) {
    return (icono: Icons.medication_outlined, color: AppColors.secondary);
  }
  return (icono: Icons.inventory_2_outlined, color: AppColors.onSurfaceMuted);
}
