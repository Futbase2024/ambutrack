import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Cabecera fija del rediseño Stitch: atrás, título, subtítulo opcional
///
/// - [mostrarAtras]: oculta la flecha en raíces de pestaña.
/// - [acciones]: botones a la derecha (menú ⋮, etc.).
/// - [inferior]: contenido bajo el título (pestañas, buscador...).
class AppCabecera extends StatelessWidget {
  const AppCabecera({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.mostrarAtras = true,
    this.acciones = const <Widget>[],
    this.inferior,
  });

  final String titulo;
  final String? subtitulo;
  final bool mostrarAtras;
  final List<Widget> acciones;
  final Widget? inferior;

  @override
  Widget build(BuildContext context) {
    final Widget? abajo = inferior;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(mostrarAtras ? 8 : 16, 4, 8, abajo == null ? 8 : 4),
              child: Row(
                children: <Widget>[
                  if (mostrarAtras) ...<Widget>[
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                      tooltip: 'Volver',
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(child: _Titulo(titulo: titulo, subtitulo: subtitulo)),
                  ...acciones,
                ],
              ),
            ),
            ?abajo,
          ],
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.titulo, required this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final String? sub = subtitulo;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.title.copyWith(color: AppColors.onSurface, letterSpacing: -0.2),
          ),
          if (sub != null && sub.isNotEmpty)
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.onSurfaceMuted,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}
