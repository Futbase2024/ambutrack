import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_text_styles.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_comunes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_traslado_datos.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Sección de datos del paciente
class DetallePacienteSection extends StatelessWidget {
  const DetallePacienteSection({required this.paciente, super.key});

  final DetallePacienteDatos paciente;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        // Nombre destacado
        Row(
          children: <Widget>[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.person, size: 16, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(paciente.nombre.toUpperCase(), style: AppTextStyles.tableHeader),
                  Text(paciente.documento, style: AppTextStyles.tableCellSmall),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(height: 1),
        const SizedBox(height: 8),
        // Grid de datos
        Row(
          children: <Widget>[
            Expanded(child: DetalleDatoItem(icono: Icons.cake_outlined, label: 'Edad', valor: paciente.edad)),
            Expanded(
              child: DetalleDatoItem(icono: Icons.wc_outlined, label: 'Sexo', valor: paciente.sexo.toUpperCase()),
            ),
            Expanded(
              child: DetalleDatoItem(icono: Icons.phone_outlined, label: 'Teléfono', valor: paciente.telefono),
            ),
            Expanded(
              child: DetalleDatoItem(icono: Icons.badge_outlined, label: 'Nº Historia', valor: paciente.numHistoria),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              flex: 2,
              child: DetalleDatoItem(icono: Icons.location_on_outlined, label: 'Dirección', valor: paciente.direccion),
            ),
            Expanded(
              child: DetalleDatoItem(
                icono: Icons.map_outlined,
                label: 'Localidad',
                valor: paciente.localidad.toUpperCase(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Sección de ruta (origen → destino)
class DetalleRutaSection extends StatelessWidget {
  const DetalleRutaSection({required this.ruta, super.key});

  final DetalleRutaDatos ruta;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // ORIGEN
        Expanded(
          child: _DetalleExtremoRutaCard(
            titulo: 'ORIGEN',
            icono: Icons.trip_origin,
            color: AppColors.success,
            extremo: ruta.origen,
          ),
        ),
        // Flecha central
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(color: AppColors.gray100, shape: BoxShape.circle),
            child: const Icon(Icons.arrow_forward, size: 14, color: AppColors.gray500),
          ),
        ),
        // DESTINO
        Expanded(
          child: _DetalleExtremoRutaCard(
            titulo: 'DESTINO',
            icono: Icons.flag,
            color: AppColors.error,
            extremo: ruta.destino,
          ),
        ),
      ],
    );
  }
}

/// Tarjeta de un extremo de la ruta (origen o destino)
class _DetalleExtremoRutaCard extends StatelessWidget {
  const _DetalleExtremoRutaCard({
    required this.titulo,
    required this.icono,
    required this.color,
    required this.extremo,
  });

  final String titulo;
  final IconData icono;
  final Color color;
  final DetalleExtremoRuta extremo;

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
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                child: Icon(icono, size: 12, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Text(titulo, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
          const SizedBox(height: 6),
          Text(extremo.tipo, style: AppTextStyles.tableCellSmall.copyWith(fontSize: 8)),
          const SizedBox(height: 2),
          Text(
            extremo.detalle.toUpperCase(),
            style: AppTextStyles.tableCellSmall.copyWith(fontWeight: FontWeight.w600),
            maxLines: 2,
          ),
          if (extremo.ubicacion != '-') ...<Widget>[
            const SizedBox(height: 2),
            Row(
              children: <Widget>[
                Icon(Icons.room_outlined, size: 10, color: color),
                const SizedBox(width: 2),
                Text(
                  extremo.ubicacion,
                  style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: color),
                ),
              ],
            ),
          ],
          const SizedBox(height: 2),
          Text(
            extremo.localidad.toUpperCase(),
            style: GoogleFonts.inter(fontSize: 9, color: AppColors.textSecondaryLight),
          ),
        ],
      ),
    );
  }
}
