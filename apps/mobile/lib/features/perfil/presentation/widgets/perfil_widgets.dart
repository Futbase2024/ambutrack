import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Sección del perfil: etiqueta gris en mayúsculas + tarjeta con filas separadas
class PerfilSeccion extends StatelessWidget {
  const PerfilSeccion({required this.titulo, required this.children, super.key});

  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final List<Widget> filas = <Widget>[];
    for (int i = 0; i < children.length; i++) {
      if (i > 0) {
        filas.add(const Divider(height: 1, thickness: 1, color: AppColors.outline));
      }
      filas.add(children[i]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            titulo.toUpperCase(),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.4,
              color: AppColors.onSurfaceMuted,
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: <BoxShadow>[
              BoxShadow(color: AppColors.onSurface.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
          child: Material(
            color: AppColors.surfaceCard,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.outline),
            ),
            child: Column(children: filas),
          ),
        ),
      ],
    );
  }
}

/// Fila de dato personal: icono primario + etiqueta gris + valor a la derecha
class PerfilDatoFila extends StatelessWidget {
  const PerfilDatoFila({required this.icono, required this.etiqueta, required this.valor, super.key});

  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: <Widget>[
            Icon(icono, size: 20, color: AppColors.primary),
            const SizedBox(width: 12),
            Text(
              etiqueta,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.onSurfaceMuted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                valor,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.onSurface,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila navegable: icono en cuadrado tintado, título y chevron (con extra opcional)
class PerfilOpcionFila extends StatelessWidget {
  const PerfilOpcionFila({
    required this.icono,
    required this.titulo,
    this.onTap,
    this.subtitulo,
    this.destacada = true,
    this.extra,
    this.cola,
    super.key,
  });

  final IconData icono;
  final String titulo;
  final String? subtitulo;
  final VoidCallback? onTap;

  /// Icono primario sobre primarySoft (true) o neutro sobre surfaceSubtle (false)
  final bool destacada;

  /// Widget antes del chevron (p. ej. contador)
  final Widget? extra;

  /// Sustituye al chevron (p. ej. un Switch o un candado)
  final Widget? cola;

  @override
  Widget build(BuildContext context) {
    final String? sub = subtitulo;
    final Widget? extraWidget = extra;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: <Widget>[
              _IconoCuadrado(icono: icono, destacada: destacada),
              const SizedBox(width: 12),
              Expanded(child: _TituloOpcion(titulo: titulo, subtitulo: sub)),
              if (extraWidget != null) ...<Widget>[extraWidget, const SizedBox(width: 8)],
              cola ?? const Icon(Icons.chevron_right_rounded, size: 22, color: AppColors.onSurfaceMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconoCuadrado extends StatelessWidget {
  const _IconoCuadrado({required this.icono, required this.destacada});

  final IconData icono;
  final bool destacada;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: destacada ? AppColors.primarySoft : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icono, size: 20, color: destacada ? AppColors.primary : AppColors.onSurface),
    );
  }
}

class _TituloOpcion extends StatelessWidget {
  const _TituloOpcion({required this.titulo, this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final String? sub = subtitulo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          titulo,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.onSurface),
        ),
        if (sub != null && sub.isNotEmpty)
          Text(sub, style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceMuted)),
      ],
    );
  }
}

/// Contador rojo de la fila de notificaciones
class PerfilContador extends StatelessWidget {
  const PerfilContador({required this.valor, super.key});

  final int valor;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.emergency,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        valor > 99 ? '99+' : '$valor',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white),
      ),
    );
  }
}
