import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';

/// Abre una hoja inferior Stitch de farmacia (no se cierra tocando fuera ni arrastrando)
Future<T?> mostrarHojaFarmacia<T>(BuildContext context, {required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: builder,
  );
}

/// Hoja Stitch: tirador, título con botón cerrar, subtítulo opcional y contenido con scroll
class RfHojaStitch extends StatelessWidget {
  const RfHojaStitch({
    super.key,
    required this.titulo,
    required this.children,
    this.subtitulo,
    this.ocupado = false,
  });

  final String titulo;
  final String? subtitulo;
  final List<Widget> children;

  /// Mientras se guarda no se puede cerrar
  final bool ocupado;

  @override
  Widget build(BuildContext context) {
    final String? sub = subtitulo;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.outline, borderRadius: BorderRadius.circular(999)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(child: Text(titulo, style: JefaturaTexto.headlineMd)),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: ocupado ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.onSurfaceMuted),
                  ),
                ],
              ),
              if (sub != null) Text(sub, style: JefaturaTexto.labelSm),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Etiqueta (label-md) encima de un campo, con separación inferior
class RfCampoEtiquetado extends StatelessWidget {
  const RfCampoEtiquetado({super.key, required this.etiqueta, required this.child});

  final String etiqueta;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(etiqueta, style: JefaturaTexto.labelMd),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// Decoración de los campos de las hojas Stitch (borde gris, fondo claro, 48 px de alto)
InputDecoration rfDecoracionCampo({String? hint, String? helper, String? error}) => InputDecoration(
  hintText: hint,
  helperText: helper,
  errorText: error,
  isDense: true,
  filled: true,
  fillColor: AppColors.surface,
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: AppColors.outline),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
  ),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
);

/// Botón principal a todo el ancho (48 px) con indicador mientras se guarda
class RfBotonPrincipal extends StatelessWidget {
  const RfBotonPrincipal({
    super.key,
    required this.texto,
    required this.onPressed,
    this.color = AppColors.primary,
    this.icono,
    this.ocupado = false,
  });

  final String texto;

  /// null deshabilita el botón
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icono;
  final bool ocupado;

  @override
  Widget build(BuildContext context) {
    final IconData? i = icono;
    final Widget etiqueta = ocupado
        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
        : Text(texto);
    return FilledButton(
      onPressed: ocupado ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: JefaturaTexto.labelLg,
      ),
      child: i == null || ocupado
          ? etiqueta
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[Icon(i, size: 20), const SizedBox(width: 8), etiqueta],
            ),
    );
  }
}
