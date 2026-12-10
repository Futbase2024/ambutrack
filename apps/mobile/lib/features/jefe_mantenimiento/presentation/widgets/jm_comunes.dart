import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/jm_inicio_cubit.dart';

/// Badge ajustado al texto y alineado a la izquierda
class JmBadge extends StatelessWidget {
  const JmBadge(this.estilo, {super.key});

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
class JmCargaView extends StatelessWidget {
  const JmCargaView({super.key, required this.carga, required this.child, this.error, this.onReintentar});

  final JmCarga carga;
  final Widget child;
  final String? error;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) {
    return switch (carga) {
      JmCarga.cargando => const AppListSkeleton(),
      JmCarga.error => AppErrorState(message: error ?? 'Error al cargar los datos', onRetry: onReintentar),
      JmCarga.listo => child,
    };
  }
}

/// Tarjeta con título de sección (y acción opcional a la derecha)
class JmSeccion extends StatelessWidget {
  const JmSeccion({super.key, required this.titulo, required this.child, this.icono, this.color, this.accion});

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
class JmVacio extends StatelessWidget {
  const JmVacio(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(texto, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted));
  }
}

/// Fila etiqueta → valor de una ficha
class JmDato extends StatelessWidget {
  const JmDato({super.key, required this.etiqueta, required this.valor});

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
