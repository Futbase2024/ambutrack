import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../cubit/jm_vencimientos_cubit.dart';
import '../utils/jm_formato.dart';
import 'jm_vencimiento_acciones.dart';
import 'jm_vencimiento_edicion.dart';

/// Hoja con el detalle de un vencimiento y sus acciones de gestión
Future<void> mostrarVencimientoSheet(BuildContext context, AlertaMantenimientoEntity alerta) {
  final JmVencimientosCubit cubit = context.read<JmVencimientosCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<JmVencimientosCubit>.value(
      value: cubit,
      child: _VencimientoSheet(alerta: alerta),
    ),
  );
}

class _VencimientoSheet extends StatelessWidget {
  const _VencimientoSheet({required this.alerta});

  final AlertaMantenimientoEntity alerta;

  @override
  Widget build(BuildContext context) {
    final String? vehiculoId = alerta.vehiculoId;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Cabecera(alerta: alerta),
              const SizedBox(height: 16),
              _Plazo(alerta: alerta),
              if (alerta.detalle.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  alerta.detalle,
                  style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w400),
                ),
              ],
              if (alerta.datos.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                for (final MapEntry<String, String> d in alerta.datos.entries)
                  JefaturaDato(etiqueta: d.key, valor: d.value),
              ],
              const SizedBox(height: 8),
              _Gestion(alerta: alerta),
              const SizedBox(height: 12),
              Text('EDITAR', style: AppTextStyles.overline.copyWith(color: AppColors.onSurfaceMuted, letterSpacing: 1)),
              const SizedBox(height: 8),
              JmVencimientoEdicion(alerta: alerta),
              const SizedBox(height: 20),
              JmVencimientoAcciones(alerta: alerta),
              if (vehiculoId != null) ...<Widget>[
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () {
                    final GoRouter router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    router.push<void>('/jefe-mantenimiento/flota/$vehiculoId');
                  },
                  icon: const Icon(Icons.airport_shuttle_outlined),
                  label: const Text('Ver ficha del vehículo'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.alerta});

  final AlertaMantenimientoEntity alerta;

  @override
  Widget build(BuildContext context) {
    final String? matricula = alerta.vehiculoMatricula?.toUpperCase();
    return Row(
      children: <Widget>[
        JefaturaIconoTintado(icono: iconoAlerta(alerta.tipo), color: colorVencimiento(alerta), tamano: 52),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(alerta.tipo.displayName, style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
              if (matricula != null && matricula.isNotEmpty)
                Text(
                  matricula,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Bloque de color con los días que faltan y la fecha límite
class _Plazo extends StatelessWidget {
  const _Plazo({required this.alerta});

  final AlertaMantenimientoEntity alerta;

  @override
  Widget build(BuildContext context) {
    final Color color = colorVencimiento(alerta);
    final DateTime? limite = alerta.fechaLimite;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('PLAZO', style: AppTextStyles.overline.copyWith(color: color, letterSpacing: 1)),
                const SizedBox(height: 4),
                Text(alerta.diasTexto, style: AppTextStyles.headline.copyWith(color: color)),
              ],
            ),
          ),
          if (limite != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text('Fecha límite', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                const SizedBox(height: 2),
                Text(
                  DateFormat('d MMM y', 'es').format(limite.toLocal()),
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Estado de gestión: pendiente / vista / pospuesta, nota y quién la gestionó
class _Gestion extends StatelessWidget {
  const _Gestion({required this.alerta});

  final AlertaMantenimientoEntity alerta;

  @override
  Widget build(BuildContext context) {
    final DateFormat f = DateFormat('d MMM y', 'es');
    final DateTime? hasta = alerta.pospuestaHasta;
    final String estado = alerta.estado == EstadoAlertaMantenimiento.pospuesta && hasta != null
        ? 'Pospuesta hasta el ${f.format(hasta.toLocal())}'
        : alerta.estado.displayName;
    final String? por = alerta.gestionadaPorNombre;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        JefaturaDato(etiqueta: 'Estado', valor: estado),
        JefaturaDato(etiqueta: 'Detectada', valor: f.format(alerta.primeraDeteccion.toLocal())),
        if (por != null && por.trim().isNotEmpty) JefaturaDato(etiqueta: 'Gestionada por', valor: por.toUpperCase()),
      ],
    );
  }
}
