import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/its_vehiculo_cubit.dart';
import '../utils/its_formato.dart';

/// Una inspección del historial: fecha, resultado, entidad, vencimiento, deficiencias y certificado
class ItsHistorialTile extends StatelessWidget {
  const ItsHistorialTile({super.key, required this.its, required this.onEditar});

  final VehiculoItsEntity its;
  final VoidCallback onEditar;

  Future<void> _verCertificado(BuildContext context) async {
    try {
      final String url = await context.read<ItsVehiculoCubit>().urlCertificado(its.documentoPath!);
      final bool ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok) {
        throw StateError('No hay ninguna aplicación para abrir el certificado');
      }
    } catch (e) {
      debugPrint('❌ [ItsHistorialTile] No se pudo abrir el certificado: $e');
      if (context.mounted) {
        await showProfessionalResultDialog(
          context,
          title: 'No se ha podido abrir',
          message: 'No se ha podido abrir el certificado. Inténtalo de nuevo.',
          icon: Icons.error_outline,
          iconColor: AppColors.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? vence = its.fechaVencimiento;
    final String detalle = <String>[
      its.entidadCertificadora,
      if ((its.numeroCertificado ?? '').isNotEmpty) 'Nº ${its.numeroCertificado}',
      if (vence != null) 'Vence ${formatoFechaIts.format(vence)}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  formatoFechaIts.format(its.fechaInspeccion),
                  style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
              ),
              IntrinsicWidth(child: AppBadgeEstado(estilo: estiloResultadoIts(its.resultado))),
            ],
          ),
          Text(detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          for (final ItsDeficiencia d in its.deficiencias) _FilaDeficiencia(deficiencia: d),
          if ((its.observaciones ?? '').isNotEmpty)
            Text('"${its.observaciones}"', style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
          _Acciones(
            onVerCertificado: its.documentoPath == null ? null : () => _verCertificado(context),
            onEditar: onEditar,
          ),
        ],
      ),
    );
  }
}

/// Ver certificado (si hay) y Editar
class _Acciones extends StatelessWidget {
  const _Acciones({required this.onVerCertificado, required this.onEditar});

  final VoidCallback? onVerCertificado;
  final VoidCallback onEditar;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        if (onVerCertificado != null)
          TextButton.icon(
            onPressed: onVerCertificado,
            icon: const Icon(Icons.description_outlined, size: 18),
            label: const Text('Ver certificado'),
          ),
        TextButton.icon(
          onPressed: onEditar,
          icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.secondaryLight),
          label: Text('Editar', style: AppTextStyles.bodySmall.copyWith(color: AppColors.secondaryLight)),
        ),
      ],
    );
  }
}

class _FilaDeficiencia extends StatelessWidget {
  const _FilaDeficiencia({required this.deficiencia});

  final ItsDeficiencia deficiencia;

  @override
  Widget build(BuildContext context) {
    final ItsDeficiencia d = deficiencia;
    final Color color = d.subsanada
        ? AppColors.success
        : (d.gravedad == ItsGravedad.grave ? AppColors.error : AppColors.warning);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: <Widget>[
          Icon(d.subsanada ? Icons.check_circle_outline : Icons.circle, size: d.subsanada ? 14 : 8, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${d.descripcion} · ${d.gravedad.etiqueta}${d.subsanada ? ' · subsanada' : ''}',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
