import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Escala tipográfica del sistema de diseño (Stitch).
///
/// Inter para toda la interfaz y JetBrains Mono para matrículas, DNI,
/// códigos de servicio e identificadores técnicos. Las cifras usan
/// `tabular-nums` para mantener la alineación vertical.
class AppTypography {
  AppTypography._();

  static const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];

  /// 28 / 700 — valores de KPI
  static TextStyle get kpiValue => GoogleFonts.inter(
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: AppColors.onSurface,
        fontFeatures: _tabular,
      );

  /// 24 / 700 — título de página
  static TextStyle get pageTitle => GoogleFonts.inter(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: AppColors.onSurface,
      );

  /// 18 / 600 — título de sección o tarjeta
  static TextStyle get sectionTitle => GoogleFonts.inter(
        fontSize: 18,
        height: 26 / 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: AppColors.onSurface,
      );

  /// 14 / 600
  static TextStyle get bodySemibold => GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      );

  /// 14 / 500
  static TextStyle get bodyMedium => GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        color: AppColors.onSurface,
      );

  /// 14 / 400
  static TextStyle get body => GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        color: AppColors.onSurface,
      );

  /// 13 / 400 — celdas de tabla y textos secundarios compactos
  static TextStyle get tableCell => GoogleFonts.inter(
        fontSize: 13,
        height: 18 / 13,
        color: AppColors.onSurface,
        fontFeatures: _tabular,
      );

  /// 12 / 600 — cabeceras de tabla (en mayúsculas)
  static TextStyle get tableHeader => GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: AppColors.onSurface,
      );

  /// 12 / 500 — etiquetas, badges y leyendas
  static TextStyle get label => GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: AppColors.onSurfaceMuted,
        fontFeatures: _tabular,
      );

  /// 13 / 500 — códigos y matrículas
  static TextStyle get monoCode => GoogleFonts.jetBrainsMono(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        color: AppColors.onSurface,
      );

  /// 12 / 500 — códigos secundarios
  static TextStyle get monoSm => GoogleFonts.jetBrainsMono(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: AppColors.onSurfaceMuted,
      );
}
