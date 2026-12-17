import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../utils/taller_formato.dart';

/// Tarjeta de una orden: nº y vehículo, estado, diagnóstico, mecánico y fecha de entrada
class TallerOrdenCard extends StatelessWidget {
  const TallerOrdenCard({super.key, required this.orden, required this.onTap});

  final OrdenReparacionEntity orden;
  final VoidCallback onTap;

  /// Finalizada con avería: el jefe debe confirmar la resolución
  bool get _pendienteConfirmar => orden.estado == EstadoOrdenReparacion.finalizada && orden.incidenciaId != null;

  Color? get _borde {
    if (_pendienteConfirmar) {
      return AppColors.success.withValues(alpha: 0.4);
    }
    return orden.prioridad == PrioridadOrdenReparacion.urgente && orden.estado.isActiva
        ? AppColors.error.withValues(alpha: 0.4)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final String diagnostico = (orden.diagnostico ?? '').trim();
    return AppTarjeta(
      onTap: onTap,
      colorBorde: _borde,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text((orden.vehiculoMatricula ?? 'Vehículo').toUpperCase(), style: JefaturaTexto.monoMd),
                    const SizedBox(height: 2),
                    Text(
                      '${orden.numeroOrden.isEmpty ? 'Orden' : orden.numeroOrden} · ${fechaCorta(orden.fechaEntrada)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: JefaturaTexto.labelSm,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppBadgeEstado(estilo: estiloEstadoOrden(orden.estado)),
            ],
          ),
          if (diagnostico.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              diagnostico,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: JefaturaTexto.labelMd.copyWith(fontSize: 15, height: 1.45),
            ),
          ],
          const SizedBox(height: 12),
          _Pie(orden: orden),
          if (_pendienteConfirmar) ...<Widget>[const SizedBox(height: 8), const _AvisoConfirmar()],
        ],
      ),
    );
  }
}

/// Mecánico asignado y prioridad
class _Pie extends StatelessWidget {
  const _Pie({required this.orden});

  final OrdenReparacionEntity orden;

  @override
  Widget build(BuildContext context) {
    final String? mecanico = orden.mecanicoNombre;
    return Row(
      children: <Widget>[
        Icon(
          mecanico == null ? Icons.person_off_outlined : Icons.engineering_outlined,
          size: 18,
          color: mecanico == null ? AppColors.warning : AppColors.onSurfaceMuted,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            mecanico ?? 'Sin asignar',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: JefaturaTexto.labelSm.copyWith(color: mecanico == null ? AppColors.warning : null),
          ),
        ),
        AppBadgeEstado(estilo: estiloPrioridadOrden(orden.prioridad)),
      ],
    );
  }
}

class _AvisoConfirmar extends StatelessWidget {
  const _AvisoConfirmar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.fact_check_outlined, size: 18, color: AppColors.success),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Pendiente de confirmar la avería',
            style: JefaturaTexto.labelSm.copyWith(color: AppColors.success, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
