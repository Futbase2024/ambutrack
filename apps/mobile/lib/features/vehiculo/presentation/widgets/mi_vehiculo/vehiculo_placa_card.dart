import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Tarjeta superior: matrícula en placa española, modelo y datos del turno
class VehiculoPlacaCard extends StatelessWidget {
  const VehiculoPlacaCard({super.key, required this.vehiculo, required this.turno});

  final VehiculoEntity vehiculo;
  final TurnoEntity turno;

  @override
  Widget build(BuildContext context) {
    final String titulo = <String>[
      <String>[vehiculo.marca, vehiculo.modelo].where((String s) => s.trim().isNotEmpty).join(' '),
      vehiculo.clasificacion ?? '',
    ].where((String s) => s.trim().isNotEmpty).join(' · ');

    return AppTarjeta(
      radio: 16,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: <Widget>[
            _PlacaMatricula(matricula: vehiculo.matricula),
            const SizedBox(height: 12),
            if (titulo.isNotEmpty)
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: AppTextStyles.title.copyWith(height: 26 / 20, letterSpacing: -0.2, color: AppColors.onSurface),
              ),
            const SizedBox(height: 2),
            Text(
              _detalle(),
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.w400,
                color: AppColors.onSurfaceMuted,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            if (vehiculo.estado != VehiculoEstado.activo) ...<Widget>[
              const SizedBox(height: 12),
              AppBadgeEstado(estilo: _estiloEstado(vehiculo.estado)),
            ],
          ],
        ),
      ),
    );
  }

  /// "Nº 12 · Base Norte · 142.495 km · Turno 08:00–20:00"
  String _detalle() {
    final String? interno = vehiculo.numeroInterno ?? vehiculo.alias;
    final double? km = vehiculo.kmActual;
    return <String>[
      if (interno != null && interno.trim().isNotEmpty) interno,
      if (vehiculo.ubicacionActual?.trim().isNotEmpty ?? false) vehiculo.ubicacionActual!,
      if (km != null && km > 0) '${NumberFormat.decimalPattern('es').format(km.round())} km',
      'Turno ${_hora(turno.horaInicio)}–${_hora(turno.horaFin)}',
    ].join(' · ');
  }

  static String _hora(String hora) => hora.length >= 5 ? hora.substring(0, 5) : hora;

  static AppBadgeEstilo _estiloEstado(VehiculoEstado estado) => switch (estado) {
        VehiculoEstado.mantenimiento => AppBadgeEstilo.aviso('En mantenimiento'),
        VehiculoEstado.reparacion => AppBadgeEstilo.error('En reparación'),
        VehiculoEstado.baja => AppBadgeEstilo.neutro('De baja'),
        VehiculoEstado.activo => AppBadgeEstilo.ok('Operativo'),
      };
}

/// Matrícula con la franja azul "E" de la placa española
class _PlacaMatricula extends StatelessWidget {
  const _PlacaMatricula({required this.matricula});

  final String matricula;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.onSurface, width: 2),
      ),
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 28,
              color: AppColors.primary,
              alignment: Alignment.bottomCenter,
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('E', style: AppTextStyles.caption.copyWith(color: Colors.white)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text(
                matricula.toUpperCase(),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: <String>['Menlo', 'Roboto Mono', 'Courier'],
                  fontSize: 24,
                  height: 30 / 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.4,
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
