import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Contador de traslados asignados al conductor
class RecursoContador extends StatelessWidget {
  const RecursoContador({required this.valor, super.key});

  final int valor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$valor traslado${valor == 1 ? '' : 's'} asignado${valor == 1 ? '' : 's'} hoy',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: valor == 0 ? AppColors.gray100 : AppColors.primarySurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$valor',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: valor == 0 ? AppColors.gray500 : AppColors.primary,
          ),
        ),
      ),
    );
  }
}

/// Caja de la tarjeta (cambia de color al arrastrar encima)
class RecursoTileCaja extends StatelessWidget {
  const RecursoTileCaja({required this.ok, required this.motivo, required this.borde, required this.child, super.key});

  final bool ok;
  final String? motivo;
  final Color borde;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ok
            ? AppColors.primarySurface
            : (motivo != null ? AppColors.error.withValues(alpha: 0.06) : Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borde, width: ok || motivo != null ? 2 : 1),
      ),
      child: child,
    );
  }
}
