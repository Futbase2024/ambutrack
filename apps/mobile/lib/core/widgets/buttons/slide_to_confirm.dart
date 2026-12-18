import 'dart:async';

import 'package:flutter/material.dart';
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
    this.alto = 64,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Future<void> Function() onConfirm;
  final bool enabled;
  final bool loading;

  /// Alto del control (64 normal; 48 en las tarjetas compactas de inicio)
  final double alto;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  static const double _umbral = 0.85;
  double _progreso = 0;

  bool get _activo => widget.enabled && !widget.loading;

  double get _alto => widget.alto;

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
                  _Relleno(color: widget.color, ancho: _alto + recorrido * _progreso, radio: _alto / 2),
                  _Etiqueta(
                    label: widget.label,
                    color: widget.color,
                    loading: widget.loading,
                    progreso: _progreso,
                    inicio: _alto + 8,
                    compacta: _alto < 56,
                  ),
                  Positioned(
                    left: recorrido * _progreso,
                    child: GestureDetector(
                      onHorizontalDragUpdate: (DragUpdateDetails d) => _onUpdate(d, recorrido),
                      onHorizontalDragEnd: (_) => _onEnd(),
                      child: _Tirador(icon: widget.icon, color: widget.color, loading: widget.loading, tamano: _alto),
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
  const _Relleno({required this.color, required this.ancho, required this.radio});

  final Color color;
  final double ancho;
  final double radio;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ancho,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(radio),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({
    required this.label,
    required this.color,
    required this.loading,
    required this.progreso,
    required this.inicio,
    required this.compacta,
  });

  final String label;
  final Color color;
  final bool loading;
  final double progreso;
  final double inicio;
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: inicio, right: AppSizes.paddingMedium),
      child: Opacity(
        opacity: (1 - progreso * 1.5).clamp(0.0, 1.0),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                loading ? 'Enviando…' : label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.button.copyWith(color: color, fontSize: compacta ? 14 : null),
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
  const _Tirador({required this.icon, required this.color, required this.loading, required this.tamano});

  final IconData icon;
  final Color color;
  final bool loading;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: loading
          ? Padding(
              padding: EdgeInsets.all(tamano * 0.3),
              child: const CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
            )
          : Icon(icon, color: Colors.white, size: tamano * 0.47),
    );
  }
}
