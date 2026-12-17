import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../notificaciones/presentation/bloc/notificaciones_bloc.dart';
import '../../../notificaciones/presentation/bloc/notificaciones_state.dart';
import '../models/home_datos_turno.dart';

/// Cabecera fija de Inicio: saludo, chip del turno y campana de notificaciones
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.nombre, required this.turno});

  /// Nombre del trabajador (se muestra en MAYÚSCULAS)
  final String nombre;
  final HomeDatosTurno turno;

  static String _saludo() {
    final int hora = DateTime.now().hour;
    if (hora < 14) {
      return 'Buenos días';
    }
    return hora < 21 ? 'Buenas tardes' : 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${_saludo()}, ${nombre.toUpperCase()}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title.copyWith(
                        color: AppColors.onSurface,
                        height: 26 / 20,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[_TurnoChip(turno: turno), const SelectorModoChip()],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const _CampanaNotificaciones(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip con el horario del turno y la matrícula del vehículo (en rojo si ya pasó la salida)
class _TurnoChip extends StatelessWidget {
  const _TurnoChip({required this.turno});

  final HomeDatosTurno turno;

  String _texto() {
    if (!turno.activo) {
      return 'Fuera de turno';
    }
    final DateFormat hm = DateFormat('HH:mm');
    final DateTime? entrada = turno.entrada;
    final DateTime? fin = turno.finPrevisto;
    final String horario = switch ((entrada, fin)) {
      (final DateTime e, final DateTime f) => 'Turno ${hm.format(e.toLocal())}-${hm.format(f.toLocal())}',
      (final DateTime e, null) => 'En turno desde ${hm.format(e.toLocal())}',
      _ => 'En turno',
    };
    final String? matricula = turno.matricula;
    return (matricula != null && matricula.isNotEmpty) ? '$horario · $matricula' : horario;
  }

  @override
  Widget build(BuildContext context) {
    final bool activo = turno.activo;
    final bool excedido = turno.minutosExcedido(DateTime.now()) != null;
    final String texto = excedido ? '${_texto()} · terminado' : _texto();
    final Color colorFondo = excedido
        ? AppColors.error.withValues(alpha: 0.12)
        : (activo ? AppColors.primarySoft : AppColors.surfaceSubtle);
    final Color colorIcono = excedido ? AppColors.error : (activo ? AppColors.primary : AppColors.onSurfaceMuted);
    final Color colorTexto =
        excedido ? AppColors.error : (activo ? AppColors.onPrimarySoft : AppColors.onSurfaceMuted);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colorFondo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            excedido ? Icons.timer_off_outlined : (activo ? Icons.schedule_rounded : Icons.schedule_outlined),
            size: 15,
            color: colorIcono,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                color: colorTexto,
                fontWeight: excedido ? FontWeight.w600 : null,
                letterSpacing: 0.1,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Campana con el contador de notificaciones sin leer
class _CampanaNotificaciones extends StatelessWidget {
  const _CampanaNotificaciones();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificacionesBloc, NotificacionesState>(
      builder: (BuildContext context, NotificacionesState state) {
        final int conteo = state.maybeWhen(loaded: (_, int conteo, _) => conteo, orElse: () => 0);
        return IconButton(
          onPressed: () => context.push('/notificaciones'),
          tooltip: conteo > 0 ? 'Notificaciones, $conteo sin leer' : 'Notificaciones',
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            fixedSize: const Size(48, 48),
          ),
          icon: Badge(
            isLabelVisible: conteo > 0,
            backgroundColor: AppColors.emergency,
            label: Text(
              conteo > 99 ? '99+' : '$conteo',
              style: AppTextStyles.caption.copyWith(color: Colors.white, height: 1),
            ),
            child: const Icon(Icons.notifications_outlined, size: 24, color: AppColors.onSurface),
          ),
        );
      },
    );
  }
}
