import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../traslado_formato.dart';

/// Etiqueta del badge: "SALIENDO" se muestra como "EN RUTA"
String etiquetaEstadoCard(EstadoTraslado? estado) {
  if (estado == null) return 'N/A';
  return estado == EstadoTraslado.saliendoOrigen ? 'EN RUTA' : estado.label;
}

/// Caja con la hora programada (degradado del color del estado)
class CardHora extends StatelessWidget {
  const CardHora({super.key, required this.traslado, required this.color, this.width});

  final TrasladoEntity traslado;
  final Color color;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[color, color.withValues(alpha: 0.8)],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        boxShadow: <BoxShadow>[
          BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 1)),
        ],
      ),
      child: FittedBox(
        child: Text(
          TrasladoFormato.hora(traslado),
          style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
        ),
      ),
    );
  }
}

/// Caja con el nombre del estado
class CardEstado extends StatelessWidget {
  const CardEstado({super.key, required this.estado, required this.color});

  final EstadoTraslado? estado;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            etiquetaEstadoCard(estado),
            maxLines: 1,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(color: color, fontWeight: FontWeight.w700, letterSpacing: 0.5),
          ),
        ),
      ),
    );
  }
}

/// Iconos de requisitos especiales (camilla, silla, ayuda, acompañante)
class CardRequisitos extends StatelessWidget {
  const CardRequisitos({super.key, required this.traslado, this.grandes = false});

  final TrasladoEntity traslado;
  final bool grandes;

  static List<(IconData, String)> iconos(TrasladoEntity t) => <(IconData, String)>[
        if (t.requiereCamilla ?? false) (Icons.bed, 'Camilla'),
        if (t.requiereSillaRuedas ?? false) (Icons.accessible, 'Silla de ruedas'),
        if (t.requiereAyuda ?? false) (Icons.people, 'Ayuda'),
        if (t.requiereAcompanante ?? false) (Icons.person_add, 'Acompañante'),
      ];

  @override
  Widget build(BuildContext context) {
    if (!(traslado.requiereEquipamientoEspecial ?? false)) return const SizedBox.shrink();
    final List<(IconData, String)> lista = iconos(traslado);
    if (grandes) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[for (final (IconData i, String l) in lista) _Circulo(icon: i, label: l)],
      );
    }
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: <Widget>[
          for (final (IconData i, String l) in lista)
            Flexible(child: FittedBox(child: Icon(i, color: AppColors.info, semanticLabel: l))),
        ],
      ),
    );
  }
}

class _Circulo extends StatelessWidget {
  const _Circulo({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      margin: const EdgeInsets.only(left: 6),
      decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.15), shape: BoxShape.circle),
      child: Icon(icon, size: 24, color: AppColors.info, semanticLabel: label),
    );
  }
}

/// Nombre del paciente con icono
class CardPaciente extends StatelessWidget {
  const CardPaciente({super.key, required this.nombre});

  final String? nombre;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.person, size: 18, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            nombre ?? 'No especificado',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Origen o destino compacto
class CardUbicacion extends StatelessWidget {
  const CardUbicacion({
    super.key,
    required this.icono,
    required this.color,
    required this.label,
    this.direccion,
    this.poblacion,
  });

  final IconData icono;
  final Color color;
  final String label;
  final String? direccion;
  final String? poblacion;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSizes.paddingSmall),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: Icon(icono, size: 18, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: AppTextStyles.overline.copyWith(color: color)),
              const SizedBox(height: 2),
              Text(
                direccion ?? 'No especificado',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900, height: 1.2),
              ),
              if (poblacion != null && poblacion!.isNotEmpty)
                Text(
                  poblacion!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(color: AppColors.gray900, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
