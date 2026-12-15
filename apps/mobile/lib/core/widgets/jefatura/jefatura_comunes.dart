import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../badges/app_badge_estado.dart';
import '../states/app_error_state.dart';
import '../states/app_list_skeleton.dart';
import '../tarjetas/app_tarjeta.dart';

/// Estado de carga común de las pantallas de los modos de jefatura
enum CargaJefatura { cargando, listo, error }

/// Badge ajustado al texto y alineado a la izquierda
class JefaturaBadge extends StatelessWidget {
  const JefaturaBadge(this.estilo, {super.key});

  final AppBadgeEstilo estilo;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(child: AppBadgeEstado(estilo: estilo)),
    );
  }
}

/// Esqueleto/error/contenido según el estado de carga
class JefaturaCargaView extends StatelessWidget {
  const JefaturaCargaView({super.key, required this.carga, required this.child, this.error, this.onReintentar});

  final CargaJefatura carga;
  final Widget child;
  final String? error;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) {
    return switch (carga) {
      CargaJefatura.cargando => const AppListSkeleton(),
      CargaJefatura.error => AppErrorState(message: error ?? 'Error al cargar los datos', onRetry: onReintentar),
      CargaJefatura.listo => child,
    };
  }
}

/// Tarjeta con título de sección (y acción opcional a la derecha)
class JefaturaSeccion extends StatelessWidget {
  const JefaturaSeccion({super.key, required this.titulo, required this.child, this.icono, this.color, this.accion});

  final String titulo;
  final Widget child;
  final IconData? icono;
  final Color? color;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final Color c = color ?? AppColors.primary;
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (icono != null) ...<Widget>[Icon(icono, size: 20, color: c), const SizedBox(width: 8)],
              Expanded(
                child: Text(titulo, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
              ),
              ?accion,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Texto gris para secciones sin elementos
class JefaturaVacio extends StatelessWidget {
  const JefaturaVacio(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(texto, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted));
  }
}

/// Fila etiqueta → valor de una ficha
class JefaturaDato extends StatelessWidget {
  const JefaturaDato({super.key, required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 130,
            child: Text(etiqueta, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
          ),
          Expanded(
            child: Text(
              valor,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Separador fino entre filas
class JefaturaDivisor extends StatelessWidget {
  const JefaturaDivisor({super.key});

  @override
  Widget build(BuildContext context) => const Divider(height: 1, color: AppColors.outline);
}

/// Indicador numérico de una fila de KPIs del Inicio (pulsable si hay [onTap])
class JefaturaKpi extends StatelessWidget {
  const JefaturaKpi({super.key, required this.valor, required this.etiqueta, required this.color, this.onTap});

  final int valor;
  final String etiqueta;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: <Widget>[
          Text('$valor', style: AppTextStyles.headline.copyWith(color: color)),
          const SizedBox(height: 2),
          Text(
            etiqueta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}
