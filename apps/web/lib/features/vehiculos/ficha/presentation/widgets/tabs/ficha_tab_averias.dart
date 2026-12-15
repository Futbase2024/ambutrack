import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/averia_gestion_columns.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Averías abiertas (sin resolver ni cerrar)
bool averiaAbierta(IncidenciaVehiculoEntity a) =>
    a.estado != EstadoIncidencia.resuelta && a.estado != EstadoIncidencia.cerrada;

/// Pestaña "Averías": incidencias reportadas del vehículo
class FichaTabAverias extends StatelessWidget {
  const FichaTabAverias({required this.averias, super.key});

  final List<IncidenciaVehiculoEntity> averias;

  @override
  Widget build(BuildContext context) {
    final List<IncidenciaVehiculoEntity> lista = List<IncidenciaVehiculoEntity>.of(averias)
      ..sort((IncidenciaVehiculoEntity a, IncidenciaVehiculoEntity b) => b.fechaReporte.compareTo(a.fechaReporte));
    final List<IncidenciaVehiculoEntity> abiertas = lista.where(averiaAbierta).toList();
    final double coste = lista.fold<double>(0, (double s, IncidenciaVehiculoEntity a) => s + (a.costoReparacion ?? 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FichaKpiRow(
          kpis: <FichaKpi>[
            FichaKpi(label: 'Abiertas', value: '${abiertas.length}', color: AppColors.warning),
            FichaKpi(
              label: 'Críticas abiertas',
              value: '${abiertas.where((IncidenciaVehiculoEntity a) => a.prioridad == PrioridadIncidencia.critica).length}',
              color: AppColors.error,
            ),
            FichaKpi(label: 'Total histórico', value: '${lista.length}'),
            FichaKpi(label: 'Coste reparaciones', value: flotaMoneda(coste)),
          ],
        ),
        FichaSeccion(
          title: 'Averías reportadas',
          subtitle: 'Notificadas por las dotaciones o registradas en Flota',
          children: <Widget>[
            if (lista.isEmpty)
              const FichaVacio('Este vehículo no tiene averías registradas')
            else
              for (final IncidenciaVehiculoEntity a in lista)
                FichaFila(
                  leading: fichaFecha(a.fechaReporte),
                  title: a.titulo,
                  subtitle: <String>[
                    a.tipo.nombre,
                    'Prioridad ${a.prioridad.nombre.toLowerCase()}',
                    if (a.reportadoPorNombre.trim().isNotEmpty) a.reportadoPorNombre.trim(),
                  ].join(' · '),
                  estado: FichaEstadoPill(text: a.estado.nombre, color: averiaEstadoColor(a.estado)),
                  trailing: a.costoReparacion == null ? null : flotaMoneda(a.costoReparacion),
                ),
          ],
        ),
      ],
    );
  }
}
