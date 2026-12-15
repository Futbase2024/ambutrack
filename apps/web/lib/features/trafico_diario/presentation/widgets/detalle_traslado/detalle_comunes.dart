import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_text_styles.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Sección con header colorido del diálogo de detalles
class DetalleSeccion extends StatelessWidget {
  const DetalleSeccion({
    required this.titulo,
    required this.icono,
    required this.color,
    required this.child,
    this.accion,
    super.key,
  });

  final String titulo;
  final IconData icono;
  final Color color;
  final Widget child;

  /// Acción opcional a la derecha de la cabecera (p. ej. botón "Registrar")
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.gray200),
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4, offset: const Offset(0, 1)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Header de sección
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
              border: Border(bottom: BorderSide(color: color.withValues(alpha: 0.15))),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
                  child: Icon(icono, size: 12, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Text(
                  titulo,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: color,
                    letterSpacing: 0.3,
                  ),
                ),
                if (accion != null) ...<Widget>[const Spacer(), accion!],
              ],
            ),
          ),
          // Contenido
          Padding(padding: const EdgeInsets.all(10), child: child),
        ],
      ),
    );
  }
}

/// Item de dato individual (icono + etiqueta + valor)
class DetalleDatoItem extends StatelessWidget {
  const DetalleDatoItem({
    required this.icono,
    required this.label,
    required this.valor,
    super.key,
  });

  final IconData icono;
  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icono, size: 12, color: AppColors.textSecondaryLight),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: AppTextStyles.tableCellSmall.copyWith(fontSize: 8)),
                Text(
                  valor,
                  style: AppTextStyles.tableCellSmall.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Item de recurso asignado (conductor, vehículo, etc.)
class DetalleRecursoItem extends StatelessWidget {
  const DetalleRecursoItem({
    required this.icono,
    required this.label,
    required this.valor,
    required this.color,
    super.key,
  });

  final IconData icono;
  final String label;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bool sinAsignar = valor == 'Sin asignar' || valor == '-' || valor.isEmpty;
    return Row(
      children: <Widget>[
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: sinAsignar ? AppColors.gray100 : color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Icon(icono, size: 12, color: sinAsignar ? AppColors.gray400 : color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: GoogleFonts.inter(fontSize: 8, color: AppColors.textSecondaryLight)),
              Text(
                valor.toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: sinAsignar ? AppColors.gray400 : AppColors.textPrimaryLight,
                  fontStyle: sinAsignar ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Item de observación individual
class DetalleObservacionItem extends StatelessWidget {
  const DetalleObservacionItem({
    required this.titulo,
    required this.texto,
    required this.icono,
    required this.color,
    super.key,
  });

  final String titulo;
  final String texto;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icono, size: 11, color: color),
              const SizedBox(width: 4),
              Text(titulo, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
          const SizedBox(height: 4),
          Text(texto, style: GoogleFonts.inter(fontSize: 10, color: AppColors.textPrimaryLight, height: 1.4)),
        ],
      ),
    );
  }
}
