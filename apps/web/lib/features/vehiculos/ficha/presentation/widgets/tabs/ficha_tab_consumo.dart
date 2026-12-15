import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/cubit/ficha_km_mensual.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_km_chart.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

const int _kMaxRepostajes = 12;

/// Pestaña "Consumo y Km": evolución mensual y últimos repostajes
class FichaTabConsumo extends StatelessWidget {
  const FichaTabConsumo({required this.vehiculo, required this.consumos, super.key});

  final VehiculoEntity vehiculo;
  final List<ConsumoCombustibleEntity> consumos;

  @override
  Widget build(BuildContext context) {
    final List<KmMensual> serie = kmUltimosMeses(consumos, DateTime.now());
    final double? media = consumoMedio(serie);
    final double kmPeriodo = serie.fold<double>(0, (double s, KmMensual m) => s + m.km);
    final DateTime desde = serie.first.mes;
    final double gasto = consumos
        .where((ConsumoCombustibleEntity c) => !c.fecha.isBefore(desde))
        .fold<double>(0, (double s, ConsumoCombustibleEntity c) => s + c.costoTotal);
    final List<ConsumoCombustibleEntity> ultimos = List<ConsumoCombustibleEntity>.of(consumos)
      ..sort((ConsumoCombustibleEntity a, ConsumoCombustibleEntity b) => b.fecha.compareTo(a.fecha));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FichaSeccion(
          title: 'Evolución mensual de kilómetros y consumo',
          subtitle: 'Últimos 6 meses · Media ${media == null ? 'sin datos' : flotaDecimal(media, sufijo: ' L/100 km')}',
          trailing: vehiculo.kmActual == null
              ? null
              : PanelPill(
                  text: '${flotaKm(vehiculo.kmActual)} totales',
                  color: AppColors.primary,
                  background: AppColors.primarySoft,
                ),
          children: <Widget>[
            if (consumos.isEmpty)
              const FichaVacio('Sin repostajes registrados: el gráfico se completa con los tickets de combustible')
            else
              FichaKmChart(serie: serie),
          ],
        ),
        const SizedBox(height: 24),
        FichaKpiRow(
          kpis: <FichaKpi>[
            FichaKpi(label: 'Km (6 meses)', value: flotaKm(kmPeriodo)),
            FichaKpi(label: 'Consumo medio', value: flotaDecimal(media, sufijo: ' L/100')),
            FichaKpi(label: 'Gasto (6 meses)', value: GestionFormatters.moneda(gasto)),
          ],
        ),
        FichaSeccion(
          title: 'Últimos repostajes',
          subtitle: consumos.length > _kMaxRepostajes ? '$_kMaxRepostajes de ${consumos.length}' : null,
          children: <Widget>[
            if (ultimos.isEmpty)
              const FichaVacio('Este vehículo no tiene repostajes registrados')
            else
              for (final ConsumoCombustibleEntity c in ultimos.take(_kMaxRepostajes))
                FichaFila(
                  leading: fichaFecha(c.fecha),
                  title: '${flotaDecimal(c.litros, sufijo: ' L')} · ${c.tipoCombustible}',
                  subtitle: <String?>[c.estacion, c.conductorNombre]
                      .whereType<String>()
                      .where((String s) => s.trim().isNotEmpty)
                      .join(' · '),
                  estado: c.consumoL100km == null
                      ? null
                      : PanelPill(
                          text: flotaDecimal(c.consumoL100km, sufijo: ' L/100'),
                          color: AppColors.secondary,
                          background: AppColors.secondarySoft,
                        ),
                  trailing: GestionFormatters.moneda(c.costoTotal),
                ),
          ],
        ),
      ],
    );
  }
}
