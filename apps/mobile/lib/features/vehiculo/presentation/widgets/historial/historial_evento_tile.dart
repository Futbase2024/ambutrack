import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/historial/evento_historial.dart';
import '../../../domain/historial/historial_eventos_builder.dart';

/// Un evento de la línea de tiempo: icono circular sobre la línea vertical
/// y tarjeta con título, fecha, autor y descripción.
///
/// Los checklists abren su detalle al pulsar.
class HistorialEventoTile extends StatelessWidget {
  const HistorialEventoTile({super.key, required this.evento, required this.esPrimero, required this.esUltimo});

  final EventoHistorial evento;
  final bool esPrimero;
  final bool esUltimo;

  static const double _icono = 40;
  static const double _separacion = 16;

  @override
  Widget build(BuildContext context) {
    final String? checklistId = evento.checklistId;
    return Stack(
      children: <Widget>[
        // Tramo de la línea vertical que une este evento con el anterior/siguiente
        if (!(esPrimero && esUltimo))
          Positioned(
            left: _icono / 2 - 1,
            top: esPrimero ? _icono / 2 : 0,
            bottom: esUltimo ? null : 0,
            height: esUltimo ? _icono / 2 : null,
            width: 2,
            child: const ColoredBox(color: AppColors.outline),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: esUltimo ? 0 : _separacion),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _IconoTipo(tipo: evento.tipo),
              const SizedBox(width: 12),
              Expanded(
                child: AppTarjeta(
                  radio: 16,
                  padding: const EdgeInsets.all(12),
                  onTap: checklistId == null ? null : () => context.push('/checklist-ambulancia/$checklistId'),
                  child: _Contenido(evento: evento),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.evento});

  final EventoHistorial evento;

  @override
  Widget build(BuildContext context) {
    final String? autor = evento.autor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Text(evento.titulo, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                HistorialFormato.fechaEvento(evento.fecha, conHora: evento.conHora),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.onSurfaceMuted,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        if (autor != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(autor, style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
        ],
        const SizedBox(height: 4),
        Text(
          evento.descripcion,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
        ),
      ],
    );
  }
}

/// Círculo de 40 con el icono y los colores del tipo de evento
class _IconoTipo extends StatelessWidget {
  const _IconoTipo({required this.tipo});

  final TipoEventoHistorial tipo;

  @override
  Widget build(BuildContext context) {
    final (IconData icono, Color color, Color fondo) = switch (tipo) {
      TipoEventoHistorial.checklist => (Icons.fact_check_outlined, AppColors.secondary, AppColors.secondarySoft),
      TipoEventoHistorial.reparacion => (Icons.build_outlined, AppColors.primary, AppColors.primarySoft),
      TipoEventoHistorial.averia => (
          Icons.report_problem_outlined,
          AppColors.emergency,
          AppColors.error.withValues(alpha: 0.15),
        ),
      TipoEventoHistorial.revision => (
          Icons.oil_barrel_outlined,
          AppColors.info,
          AppColors.info.withValues(alpha: 0.15),
        ),
      TipoEventoHistorial.itv => (
          Icons.verified_outlined,
          AppColors.warning,
          AppColors.warning.withValues(alpha: 0.15),
        ),
    };
    return Container(
      width: HistorialEventoTile._icono,
      height: HistorialEventoTile._icono,
      decoration: BoxDecoration(
        // Fondo opaco bajo el color suave para tapar la línea vertical
        color: Color.alphaBlend(fondo, AppColors.surface),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surfaceCard, width: 2),
      ),
      child: Icon(icono, size: 20, color: color),
    );
  }
}
