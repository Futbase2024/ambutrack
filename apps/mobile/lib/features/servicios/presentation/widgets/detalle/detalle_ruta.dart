import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../traslado_formato.dart';
import 'detalle_acciones_externas.dart';
import 'detalle_seccion.dart';

/// Sección RUTA: origen y destino con botón "Navegar", requisitos y prioridad
class DetalleRuta extends StatelessWidget {
  const DetalleRuta({super.key, required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    return DetalleSeccion(
      icon: Icons.route,
      titulo: 'RUTA · ${TrasladoFormato.fecha(t)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Punto(etiqueta: 'ORIGEN', direccion: t.origenCompleto, poblacion: t.poblacionOrigen, color: AppColors.success),
          const Padding(
            padding: EdgeInsets.only(left: 5),
            child: SizedBox(height: 20, child: VerticalDivider(width: 2, thickness: 2, color: AppColors.gray300)),
          ),
          _Punto(etiqueta: 'DESTINO', direccion: t.destinoCompleto, poblacion: t.poblacionDestino, color: AppColors.error),
          if (t.prioridad <= 3) ...<Widget>[
            const SizedBox(height: AppSizes.spacingMedium),
            const _Etiqueta(icon: Icons.priority_high, texto: 'PRIORIDAD ALTA', color: AppColors.highPriority),
          ],
          if (t.requiereEquipamientoEspecial ?? false) ...<Widget>[
            const SizedBox(height: AppSizes.spacingMedium),
            Wrap(
              spacing: AppSizes.spacingSmall,
              runSpacing: AppSizes.spacingSmall,
              children: <Widget>[
                if (t.requiereCamilla ?? false) const _Etiqueta(icon: Icons.bed_outlined, texto: 'Camilla'),
                if (t.requiereSillaRuedas ?? false) const _Etiqueta(icon: Icons.accessible, texto: 'Silla'),
                if (t.requiereAyuda ?? false) const _Etiqueta(icon: Icons.people_outline, texto: 'Ayuda'),
                if (t.requiereAcompanante ?? false) const _Etiqueta(icon: Icons.person_add_outlined, texto: 'Acompañante'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Punto extends StatelessWidget {
  const _Punto({required this.etiqueta, required this.direccion, required this.poblacion, required this.color});

  final String etiqueta;
  final String? direccion;
  final String? poblacion;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final String destino = <String?>[direccion, poblacion].whereType<String>().where((String s) => s.isNotEmpty).join(', ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(etiqueta, style: AppTextStyles.overline),
              const SizedBox(height: AppSizes.spacingXSmall),
              Text(direccion ?? 'No especificado', style: AppTextStyles.body),
              if (poblacion != null)
                Text(poblacion!, style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        if (destino.isNotEmpty)
          IconButton.filledTonal(
            onPressed: () => DetalleAccionesExternas.navegar(context, destino),
            icon: const Icon(Icons.navigation_outlined),
            tooltip: 'Navegar a ${etiqueta.toLowerCase()}',
            style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
          ),
      ],
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.icon, required this.texto, this.color = AppColors.gray700});

  final IconData icon;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(texto, style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
