import 'package:flutter/material.dart';

import '../../../../../core/theme/app_sizes.dart';

/// Estilos compartidos por las tarjetas del módulo de vehículo.
abstract final class VehiculoCardStyles {
  /// Sombra suave estándar de tarjetas y cabeceras.
  static final List<BoxShadow> sombraSuave = <BoxShadow>[
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.05),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];

  /// Decoración de tarjeta blanca redondeada con borde opcional.
  static BoxDecoration tarjeta({Color? borde}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      border: borde == null ? null : Border.all(color: borde.withValues(alpha: 0.3)),
      boxShadow: sombraSuave,
    );
  }

  static const List<String> _meses = <String>[
    'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', //
    'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
  ];

  /// Fecha corta: "5 Mar 2026".
  static String fechaCorta(DateTime fecha) {
    return '${fecha.day} ${_meses[fecha.month - 1]} ${fecha.year}';
  }

  /// Fecha con hora: "5 Mar 2026 - 08:30".
  static String fechaHora(DateTime fecha) {
    final String hh = fecha.hour.toString().padLeft(2, '0');
    final String mm = fecha.minute.toString().padLeft(2, '0');
    return '${fechaCorta(fecha)} - $hh:$mm';
  }
}
