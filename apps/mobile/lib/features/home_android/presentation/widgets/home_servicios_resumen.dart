import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../servicios/domain/ruta_compartida_conductor.dart';
import '../../../servicios/presentation/widgets/tipo_traslado_ui.dart';

/// Resumen en una línea: "HOY · 5 SERVICIOS  3 idas · 2 vueltas · 2 a bordo  ● ○ ○ ○ ○".
/// Un punto por servicio (en orden) coloreado según ida o vuelta; el primero,
/// la siguiente acción, va relleno. Con 2 o más por confirmar añade una línea
/// con "Confirmar todos".
class HomeServiciosResumen extends StatelessWidget {
  const HomeServiciosResumen({super.key, required this.traslados, this.porConfirmar = 0, this.onConfirmarTodos});

  final List<TrasladoEntity> traslados;

  /// Servicios de hoy pendientes de confirmar la recepción
  final int porConfirmar;
  final VoidCallback? onConfirmarTodos;

  String get _detalle {
    final int idas = traslados.where((TrasladoEntity t) => TipoTrasladoUi.de(t) == TipoTrasladoUi.ida).length;
    final int vueltas = traslados.where((TrasladoEntity t) => TipoTrasladoUi.de(t) == TipoTrasladoUi.vuelta).length;
    final int aBordo = traslados.where(RutaCompartidaConductor.recogido).length;
    return <String>[
      if (idas > 0) '$idas ${idas == 1 ? 'ida' : 'idas'}',
      if (vueltas > 0) '$vueltas ${vueltas == 1 ? 'vuelta' : 'vueltas'}',
      if (aBordo > 0) '$aBordo a bordo',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final int n = traslados.length;
    final VoidCallback? onConfirmarTodos = this.onConfirmarTodos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              'HOY · $n ${n == 1 ? 'SERVICIO' : 'SERVICIOS'}',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurface, letterSpacing: 0.6),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _detalle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ),
            const SizedBox(width: 8),
            for (int i = 0; i < n && i < _maxPuntos; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 5),
              _Punto(color: TipoTrasladoUi.colorDe(traslados[i]), relleno: i == 0),
            ],
          ],
        ),
        if (porConfirmar >= 2 && onConfirmarTodos != null)
          _LineaConfirmar(cantidad: porConfirmar, onConfirmar: onConfirmarTodos),
      ],
    );
  }

  static const int _maxPuntos = 12;
}

/// "3 por confirmar · Confirmar todos"
class _LineaConfirmar extends StatelessWidget {
  const _LineaConfirmar({required this.cantidad, required this.onConfirmar});

  final int cantidad;
  final VoidCallback onConfirmar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.mark_email_unread_outlined, size: 16, color: AppColors.success),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '$cantidad por confirmar',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface),
          ),
        ),
        TextButton.icon(
          onPressed: onConfirmar,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.success,
            minimumSize: const Size(48, 40),
            textStyle: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w700),
          ),
          icon: const Icon(Icons.done_all_rounded, size: 18),
          label: const Text('Confirmar todos'),
        ),
      ],
    );
  }
}

/// Punto de 12 px: relleno (servicio actual) o solo borde
class _Punto extends StatelessWidget {
  const _Punto({required this.color, required this.relleno});

  final Color color;
  final bool relleno;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: relleno ? color : AppColors.surfaceCard,
        border: Border.all(color: color, width: 2),
      ),
    );
  }
}
