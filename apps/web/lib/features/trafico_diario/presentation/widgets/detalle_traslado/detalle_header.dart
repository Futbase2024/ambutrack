import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_text_styles.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_traslado_datos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_traslado_format.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Header profesional con estado destacado y prioridad
class DetalleHeader extends StatelessWidget {
  const DetalleHeader({required this.datos, required this.codigo, super.key});

  final DetalleTrasladoDatos datos;
  final String? codigo;

  @override
  Widget build(BuildContext context) {
    final Color colorTipo = datos.esIda ? AppColors.success : AppColors.info;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[colorTipo.withValues(alpha: 0.08), colorTipo.withValues(alpha: 0.02)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12)),
        border: Border(bottom: BorderSide(color: colorTipo.withValues(alpha: 0.2))),
      ),
      child: Row(
        children: <Widget>[
          // Icono tipo traslado
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colorTipo.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colorTipo.withValues(alpha: 0.3)),
            ),
            child: Icon(
              datos.esIda ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
              color: colorTipo,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // Información principal
          Expanded(child: _DetalleHeaderInfo(datos: datos, codigo: codigo, colorTipo: colorTipo)),
          // Badges de estado y prioridad
          _DetalleHeaderBadges(estado: datos.estado, prioridad: datos.prioridad),
        ],
      ),
    );
  }
}

/// Título, código, fecha y hora del traslado
class _DetalleHeaderInfo extends StatelessWidget {
  const _DetalleHeaderInfo({required this.datos, required this.codigo, required this.colorTipo});

  final DetalleTrasladoDatos datos;
  final String? codigo;
  final Color colorTipo;

  @override
  Widget build(BuildContext context) {
    final String? codigoTexto = codigo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text('TRASLADO DE ${datos.tipoTraslado}', style: AppTextStyles.h6),
            if (codigoTexto != null && codigoTexto.isNotEmpty) ...<Widget>[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: AppColors.gray100, borderRadius: BorderRadius.circular(4)),
                child: Text(
                  '#$codigoTexto',
                  style: GoogleFonts.robotoMono(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            Icon(Icons.calendar_today, size: 12, color: colorTipo),
            const SizedBox(width: 4),
            Text(datos.fechaTraslado.toUpperCase(), style: AppTextStyles.badgeDark),
            const SizedBox(width: 12),
            Icon(Icons.access_time_filled, size: 12, color: colorTipo),
            const SizedBox(width: 4),
            Text(
              datos.horaProgramada,
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: colorTipo),
            ),
          ],
        ),
      ],
    );
  }
}

/// Badges de estado y prioridad del header
class _DetalleHeaderBadges extends StatelessWidget {
  const _DetalleHeaderBadges({required this.estado, required this.prioridad});

  final String estado;
  final int prioridad;

  @override
  Widget build(BuildContext context) {
    final Color colorEstado = DetalleTrasladoFormat.colorEstado(estado);
    final Color colorPrioridad = DetalleTrasladoFormat.colorPrioridad(prioridad);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colorEstado,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            estado.toUpperCase(),
            style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: colorPrioridad.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colorPrioridad.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.flag, size: 10, color: colorPrioridad),
              const SizedBox(width: 2),
              Text(
                'P$prioridad',
                style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w700, color: colorPrioridad),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
