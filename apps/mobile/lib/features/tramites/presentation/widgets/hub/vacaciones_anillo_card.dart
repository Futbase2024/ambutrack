import 'dart:math' as math;

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/loading/app_skeleton.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../cubit/saldos_tramites_cubit.dart';

/// Tarjeta con el anillo de días de vacaciones disponibles del año
class VacacionesAnilloCard extends StatelessWidget {
  const VacacionesAnilloCard({super.key, required this.state});

  final SaldosTramitesState state;

  @override
  Widget build(BuildContext context) {
    final SaldosTramitesState s = state;
    if (s is SaldosTramitesCargando) {
      return const AppSkeleton(height: 120, radius: 12);
    }
    final SaldoAusenciaEntity? saldo = s.vacaciones;
    final int anio = DateTime.now().year;
    return AppTarjeta(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: <Widget>[
          _Anillo(saldo: saldo),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Vacaciones $anio', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
                const SizedBox(height: 4),
                Text(
                  _texto(s, saldo),
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _texto(SaldosTramitesState s, SaldoAusenciaEntity? saldo) {
    if (s is SaldosTramitesError) return 'No se pudo cargar tu saldo de vacaciones.';
    if (saldo == null) return 'Tu empresa aún no ha configurado los días de vacaciones.';
    final int d = saldo.diasDisponibles;
    if (d < 0) return 'Has solicitado ${-d} ${-d == 1 ? 'día' : 'días'} más de los que te corresponden.';
    final String pendientes = saldo.diasPendientes > 0 ? ' (${saldo.diasPendientes} pendientes de aprobar)' : '';
    final String disponibles = d == 1 ? 'disponible' : 'disponibles';
    return 'Tienes $d ${saldo.computoDias.etiquetaDias(d)} $disponibles este año$pendientes.';
  }
}

/// Anillo de progreso: días disponibles sobre el total
class _Anillo extends StatelessWidget {
  const _Anillo({required this.saldo});

  final SaldoAusenciaEntity? saldo;

  @override
  Widget build(BuildContext context) {
    final SaldoAusenciaEntity? s = saldo;
    final int total = s?.diasTotales ?? 0;
    final int disponibles = s == null ? 0 : math.max(0, s.diasDisponibles);
    final double progreso = total == 0 ? 0 : disponibles / total;
    return SizedBox(
      width: 80,
      height: 80,
      child: CustomPaint(
        painter: _AnilloPainter(progreso: progreso),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                s == null ? '–' : '$disponibles',
                style: AppTextStyles.headline.copyWith(
                  color: AppColors.primary,
                  height: 1.1,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              if (s != null) Text('de $total', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnilloPainter extends CustomPainter {
  const _AnilloPainter({required this.progreso});

  final double progreso;

  @override
  void paint(Canvas canvas, Size size) {
    const double grosor = 8;
    final Rect rect = Offset.zero & size;
    final Rect arco = rect.deflate(grosor / 2);
    final Paint fondo = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor;
    canvas.drawArc(arco, 0, 2 * math.pi, false, fondo);
    if (progreso <= 0) return;
    final Paint valor = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = grosor;
    canvas.drawArc(arco, -math.pi / 2, 2 * math.pi * progreso.clamp(0, 1), false, valor);
  }

  @override
  bool shouldRepaint(_AnilloPainter oldDelegate) => oldDelegate.progreso != progreso;
}
