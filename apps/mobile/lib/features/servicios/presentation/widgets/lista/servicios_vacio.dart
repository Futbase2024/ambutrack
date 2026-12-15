import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Estado vacío del día elegido (diseño Stitch "Mis servicios (Vacío)")
///
/// Ilustración, mensaje, botón "Actualizar" y, si el día no es hoy, "Volver a hoy".
class ServiciosVacio extends StatelessWidget {
  const ServiciosVacio({
    super.key,
    required this.esHoy,
    required this.onActualizar,
    required this.onVolverHoy,
  });

  final bool esHoy;
  final Future<void> Function() onActualizar;
  final VoidCallback onVolverHoy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const _Ilustracion(),
          const SizedBox(height: 24),
          Text(
            esHoy ? 'No tienes servicios hoy' : 'No tienes servicios este día',
            textAlign: TextAlign.center,
            style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            'Cuando coordinación te asigne un traslado, aparecerá aquí automáticamente.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w400,
              color: AppColors.onSurfaceMuted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          _BotonActualizar(onPressed: onActualizar),
          if (!esHoy) ...<Widget>[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onVolverHoy,
              style: TextButton.styleFrom(foregroundColor: AppColors.primary, textStyle: AppTextStyles.subtitle),
              child: const Text('Volver a hoy'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Ambulancia frente al hospital, en tarjeta redondeada
class _Ilustracion extends StatelessWidget {
  const _Ilustracion();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.outline),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            'lib/assets/images/servicios_vacio.png',
            fit: BoxFit.cover,
            semanticLabel: 'Ambulancia aparcada frente a un hospital',
          ),
        ),
      ),
    );
  }
}

/// Botón contorneado "Actualizar" con spinner mientras refresca
class _BotonActualizar extends StatefulWidget {
  const _BotonActualizar({required this.onPressed});

  final Future<void> Function() onPressed;

  @override
  State<_BotonActualizar> createState() => _BotonActualizarState();
}

class _BotonActualizarState extends State<_BotonActualizar> {
  bool _actualizando = false;

  Future<void> _pulsar() async {
    setState(() => _actualizando = true);
    try {
      await widget.onPressed();
    } finally {
      if (mounted) setState(() => _actualizando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _actualizando ? null : _pulsar,
      icon: _actualizando
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
            )
          : const Icon(Icons.refresh_rounded, size: 20, color: AppColors.primary),
      label: const Text('Actualizar'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.onSurface,
        backgroundColor: AppColors.surfaceCard,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 28),
        side: const BorderSide(color: AppColors.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: AppTextStyles.subtitle,
      ),
    );
  }
}
