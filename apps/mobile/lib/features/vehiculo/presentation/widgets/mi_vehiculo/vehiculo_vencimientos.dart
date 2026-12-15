import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Tarjetas de estado administrativo: próxima ITV, próxima revisión, seguro y caducidad
class VehiculoVencimientos extends StatelessWidget {
  const VehiculoVencimientos({super.key, required this.vehiculo});

  final VehiculoEntity vehiculo;

  /// Días de antelación con los que un vencimiento pasa a "Próximo"
  static const int diasAviso = 30;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _VencimientoCard(titulo: 'Próxima ITV', fecha: vehiculo.proximaItv),
        const SizedBox(height: 8),
        _VencimientoCard(titulo: 'Próxima revisión', fecha: vehiculo.proximoMantenimiento),
        const SizedBox(height: 8),
        _VencimientoCard(titulo: 'Seguro', fecha: vehiculo.fechaVencimientoSeguro),
        const SizedBox(height: 8),
        _VencimientoCard(titulo: 'Caducidad del vehículo', fecha: vehiculo.fechaCaducidad),
      ],
    );
  }

  /// Vencido (antes de hoy), Próximo (≤ [diasAviso] días) o Al día
  static AppBadgeEstilo estiloPara(DateTime? fecha, {DateTime? ahora}) {
    if (fecha == null) {
      return AppBadgeEstilo.neutro('Sin programar');
    }
    final DateTime hoy = DateUtils.dateOnly(ahora ?? DateTime.now());
    final int dias = DateUtils.dateOnly(fecha).difference(hoy).inDays;
    if (dias < 0) {
      return AppBadgeEstilo.error('Vencido');
    }
    if (dias <= diasAviso) {
      return AppBadgeEstilo.aviso('Próximo');
    }
    return AppBadgeEstilo.ok('Al día');
  }
}

/// Fila con título, fecha y badge de estado
class _VencimientoCard extends StatelessWidget {
  const _VencimientoCard({required this.titulo, required this.fecha});

  final String titulo;
  final DateTime? fecha;

  @override
  Widget build(BuildContext context) {
    final DateTime? f = fecha;
    return AppTarjeta(
      radio: 16,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(titulo, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
                const SizedBox(height: 2),
                Text(
                  f == null ? '—' : DateFormat('dd/MM/yyyy').format(f),
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.onSurfaceMuted,
                    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppBadgeEstado(estilo: VehiculoVencimientos.estiloPara(f)),
        ],
      ),
    );
  }
}
