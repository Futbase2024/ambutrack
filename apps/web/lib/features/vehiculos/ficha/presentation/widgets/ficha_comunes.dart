import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:material_ui/material_ui.dart';

/// Fecha corta o marcador de vacío
String fichaFecha(DateTime? f) => f == null ? GestionFormatters.vacio : GestionFormatters.fecha(f);

/// Tarjeta de sección de la ficha con título, subtítulo y acción opcional
class FichaSeccion extends StatelessWidget {
  const FichaSeccion({required this.title, required this.children, this.subtitle, this.trailing, super.key});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          PanelCardHeader(title: title, subtitle: subtitle, trailing: trailing),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

/// Píldora de estado con punto de color
class FichaEstadoPill extends StatelessWidget {
  const FichaEstadoPill({required this.text, required this.color, super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return PanelPill(text: text, color: color, background: color.withValues(alpha: 0.1), dot: true);
  }
}

/// Par etiqueta / valor con separador inferior (resumen técnico, datos generales)
class FichaDato extends StatelessWidget {
  const FichaDato({required this.label, this.value, this.child, this.mono = false, super.key});

  final String label;
  final String? value;
  final Widget? child;

  /// Valor en JetBrains Mono (matrícula, bastidor, pólizas…)
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final String texto = (value == null || value!.trim().isEmpty) ? GestionFormatters.vacio : value!;
    final bool vacio = texto == GestionFormatters.vacio;
    final TextStyle base = mono ? AppTypography.monoCode : AppTypography.bodyMedium;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(label, style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: child ??
                  Text(
                    texto,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: base.copyWith(color: vacio ? AppColors.disabled : AppColors.onSurface),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila de listado: código o fecha a la izquierda, texto principal, estado y dato final
class FichaFila extends StatelessWidget {
  const FichaFila({
    required this.leading,
    required this.title,
    this.subtitle,
    this.estado,
    this.trailing,
    this.onTap,
    super.key,
  });

  final String leading;
  final String title;
  final String? subtitle;
  final Widget? estado;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
        child: Row(
          children: <Widget>[
            SizedBox(width: 96, child: Text(leading, style: AppTypography.monoSm)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.bodyMedium),
                  if (subtitle != null && subtitle!.trim().isNotEmpty)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                ],
              ),
            ),
            if (estado != null) ...<Widget>[const SizedBox(width: 12), estado!],
            if (trailing != null)
              SizedBox(
                width: 110,
                child: Text(trailing!, textAlign: TextAlign.right, style: AppTypography.tableCell),
              ),
          ],
        ),
      ),
    );
  }
}

/// Mensaje de lista vacía dentro de una sección
class FichaVacio extends StatelessWidget {
  const FichaVacio(this.mensaje, {super.key});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        mensaje,
        textAlign: TextAlign.center,
        style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
      ),
    );
  }
}

/// Indicador de carga dentro de una sección
class FichaCargando extends StatelessWidget {
  const FichaCargando({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
      ),
    );
  }
}

/// Mini-KPI de cabecera de pestaña (contadores)
class FichaKpi extends StatelessWidget {
  const FichaKpi({required this.label, required this.value, this.color, super.key});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfacePage,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label.toUpperCase(), style: AppTypography.tableHeader.copyWith(color: AppColors.onSurfaceMuted)),
            const SizedBox(height: 6),
            Text(value, style: AppTypography.sectionTitle.copyWith(color: color ?? AppColors.onSurface)),
          ],
        ),
      ),
    );
  }
}

/// Fila de KPIs con separación uniforme
class FichaKpiRow extends StatelessWidget {
  const FichaKpiRow({required this.kpis, super.key});

  final List<FichaKpi> kpis;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < kpis.length; i++) ...<Widget>[if (i > 0) const SizedBox(width: 12), kpis[i]],
        ],
      ),
    );
  }
}
