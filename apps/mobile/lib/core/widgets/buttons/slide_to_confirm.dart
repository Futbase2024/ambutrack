import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';

/// Botón "deslizar para confirmar"
///
/// Evita toques accidentales (ambulancia en marcha, guantes) sin necesidad de
/// un diálogo de confirmación. Vibra al completar.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onConfirm,
    this.enabled = true,
    this.loading = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Future<void> Function() onConfirm;
  final bool enabled;
  final bool loading;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  static const double _alto = 64;
  static const double _umbral = 0.85;
  double _progreso = 0;

  bool get _activo => widget.enabled && !widget.loading;

  void _onUpdate(DragUpdateDetails d, double recorrido) {
    if (!_activo) return;
    setState(() => _progreso = (_progreso + d.delta.dx / recorrido).clamp(0.0, 1.0));
  }

  Future<void> _onEnd() async {
    if (!_activo) return;
    if (_progreso >= _umbral) {
      setState(() => _progreso = 1);
      unawaited(HapticFeedback.heavyImpact());
      await widget.onConfirm();
    } else {
      unawaited(HapticFeedback.selectionClick());
    }
    if (mounted) setState(() => _progreso = 0);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: _activo,
      label: 'Deslizar para ${widget.label}',
      onTap: _activo ? widget.onConfirm : null,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final double recorrido = c.maxWidth - _alto;
          return Opacity(
            opacity: widget.enabled ? 1 : 0.5,
            child: Container(
              height: _alto,
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(_alto / 2),
                border: Border.all(color: widget.color, width: 2),
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  _Relleno(color: widget.color, ancho: _alto + recorrido * _progreso),
                  _Etiqueta(label: widget.label, color: widget.color, loading: widget.loading, progreso: _progreso),
                  Positioned(
                    left: recorrido * _progreso,
                    child: GestureDetector(
                      onHorizontalDragUpdate: (DragUpdateDetails d) => _onUpdate(d, recorrido),
                      onHorizontalDragEnd: (_) => _onEnd(),
                      child: _Tirador(icon: widget.icon, color: widget.color, loading: widget.loading),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Relleno extends StatelessWidget {
  const _Relleno({required this.color, required this.ancho});

  final Color color;
  final double ancho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ancho,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(32),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.label, required this.color, required this.loading, required this.progreso});

  final String label;
  final Color color;
  final bool loading;
  final double progreso;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 72, right: AppSizes.paddingMedium),
      child: Opacity(
        opacity: (1 - progreso * 1.5).clamp(0.0, 1.0),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                loading ? 'Enviando…' : label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.button.copyWith(color: color),
              ),
            ),
            Icon(Icons.keyboard_double_arrow_right, color: color),
          ],
        ),
      ),
    );
  }
}

class _Tirador extends StatelessWidget {
  const _Tirador({required this.icon, required this.color, required this.loading});

  final IconData icon;
  final Color color;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: loading
          ? const Padding(
              padding: EdgeInsets.all(AppSizes.paddingMedium + 4),
              child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
            )
          : Icon(icon, color: Colors.white, size: 30),
    );
  }
}
