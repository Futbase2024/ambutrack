import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Utilidades visuales compartidas por los asistentes de transferencia
class TransferenciaFormato {
  const TransferenciaFormato._();

  static final DateFormat _fecha = DateFormat('dd/MM/yyyy');

  static String fecha(DateTime? f) => f == null ? 'Sin caducidad' : _fecha.format(f);

  static String lote(String? l) => (l == null || l.trim().isEmpty) ? 'Sin lote' : l;

  static String unidades(num n, String? unidad) {
    final String u = (unidad == null || unidad.isEmpty) ? 'uds' : unidad;
    return '${n.floor()} $u';
  }

  /// Días hasta la caducidad (null si no caduca)
  static int? diasHasta(DateTime? f) {
    if (f == null) {
      return null;
    }
    final DateTime hoy = DateTime.now();
    return DateTime(f.year, f.month, f.day).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
  }

  /// Color según cercanía de la caducidad: rojo < 30 días, ámbar < 90, verde resto
  static Color caducidadColor(DateTime? f) {
    final int? dias = diasHasta(f);
    if (dias == null) {
      return AppColors.gray500;
    }
    if (dias < 30) {
      return AppColors.error;
    }
    return dias < 90 ? AppColors.warning : AppColors.success;
  }
}

/// Etiqueta compacta de color (ajustada al texto)
class TransferenciaBadge extends StatelessWidget {
  const TransferenciaBadge({required this.label, required this.color, this.icon, super.key});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 13, color: color),
                const SizedBox(width: 4),
              ],
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Título de sección dentro de un paso del asistente
class TransferenciaSeccion extends StatelessWidget {
  const TransferenciaSeccion(this.titulo, {this.trailing, super.key});

  final String titulo;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Row(
        children: <Widget>[
          Text(
            titulo.toUpperCase(),
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.gray500,
            ),
          ),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Aviso con icono (info / advertencia) dentro de un paso
class TransferenciaAviso extends StatelessWidget {
  const TransferenciaAviso({required this.texto, this.color = AppColors.info, this.icon = Icons.info_outline, super.key});

  final String texto;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: const TextStyle(fontSize: 12.5, color: AppColors.gray700, height: 1.4))),
        ],
      ),
    );
  }
}
