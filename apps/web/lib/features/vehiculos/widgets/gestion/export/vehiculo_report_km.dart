import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report.dart';
import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report_grid.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_column.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_gestion_columns.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_km_anual.dart';

/// Informe de kilometraje: promedio de km/año por clasificación (A1, A2, C) y, debajo,
/// el listado de la rejilla separado por clasificación
class VehiculoReportKm {
  const VehiculoReportKm._();

  static const GestionReportAlign _der = GestionReportAlign.right;

  /// [vs] llegan ya filtrados y ordenados como en la rejilla; se respeta ese orden dentro de cada
  /// clasificación. [columnas]: las elegidas para el detalle (todas las de la rejilla si es null).
  static GestionReport resumen(
    List<VehiculoEntity> vs, {
    required String filtros,
    List<GestionColumn<VehiculoEntity>>? columnas,
  }) {
    final DateTime hoy = DateTime.now();
    final Map<String, List<VehiculoEntity>> grupos = _agrupar(vs);
    final List<VehiculoEntity> validos = vs.where((VehiculoEntity v) => vehiculoCuentaEnPromedio(v, hoy: hoy)).toList();
    return GestionReport(
      title: 'Resumen de kilometraje por clasificación',
      subtitle: filtros,
      summary: <GestionReportField>[
        GestionReportField('Vehículos', vs.length),
        GestionReportField('En el promedio', validos.length),
        GestionReportField('Km/año medio (flota)', _media(validos, hoy)),
      ],
      sections: <GestionReportSection>[
        GestionReportTable(
          title: 'Promedio por clasificación',
          sheetName: 'Por clasificación',
          columns: const <GestionReportColumn>[
            GestionReportColumn('Clasificación', flex: 1.2),
            GestionReportColumn('Vehículos', flex: 0.8, align: _der),
            GestionReportColumn('En promedio', flex: 0.8, align: _der),
            GestionReportColumn('Km medios', align: _der),
            GestionReportColumn('Km/año medio', align: _der),
            GestionReportColumn('Km/año mín.', align: _der),
            GestionReportColumn('Km/año máx.', align: _der),
          ],
          rows: <List<Object?>>[
            for (final MapEntry<String, List<VehiculoEntity>> g in grupos.entries) _filaGrupo(g.key, g.value, hoy),
          ],
          emptyMessage: 'Ningún vehículo coincide con los filtros',
          footer: 'Km/año = km actuales ÷ años en servicio (desde la adquisición o, si no consta, desde el año '
              'de fabricación). Los vehículos con menos de 6 meses no cuentan en los promedios.',
        ),
        // Detalle idéntico a la rejilla (columnas, orden de filas y estilos), un bloque por clasificación
        for (final MapEntry<String, List<VehiculoEntity>> g in grupos.entries)
          gestionReportTableFromGrid<VehiculoEntity>(
            title: '${g.key} · ${g.value.length} vehículos',
            sheetName: g.key,
            columns: columnas ?? vehiculoGestionColumns,
            rows: g.value,
          ),
      ],
    );
  }

  /// Agrupa por clasificación (A1, A2, C..., "Sin clasificar" al final) manteniendo el orden de la rejilla
  static Map<String, List<VehiculoEntity>> _agrupar(List<VehiculoEntity> vs) {
    final Map<String, List<VehiculoEntity>> grupos = <String, List<VehiculoEntity>>{};
    for (final VehiculoEntity v in vs) {
      grupos.putIfAbsent(vehiculoClasificacionLabel(v), () => <VehiculoEntity>[]).add(v);
    }
    final List<String> claves = grupos.keys.toList()
      ..sort((String a, String b) {
        if (a == kVehiculoSinClasificacion || b == kVehiculoSinClasificacion) {
          return a == b ? 0 : (a == kVehiculoSinClasificacion ? 1 : -1);
        }
        return a.compareTo(b);
      });
    return <String, List<VehiculoEntity>>{for (final String c in claves) c: grupos[c]!};
  }

  static List<Object?> _filaGrupo(String clasificacion, List<VehiculoEntity> vs, DateTime hoy) {
    final List<VehiculoEntity> validos = vs.where((VehiculoEntity v) => vehiculoCuentaEnPromedio(v, hoy: hoy)).toList();
    final List<int> kmAnual = <int>[for (final VehiculoEntity v in validos) vehiculoKmAnual(v, hoy: hoy)!]..sort();
    final double kmTotal = validos.fold<double>(0, (double s, VehiculoEntity v) => s + v.kmActual!);
    final int? kmMedio = validos.isEmpty ? null : (kmTotal / validos.length).round();
    final int? minimo = kmAnual.firstOrNull;
    final int? maximo = kmAnual.lastOrNull;
    return <Object?>[
      GestionCell(clasificacion, bold: true),
      vs.length,
      validos.length,
      kmMedio,
      GestionCell(_media(validos, hoy), bold: true),
      minimo,
      maximo,
    ];
  }

  /// Media de km/año de los vehículos (cada vehículo pesa igual)
  static int? _media(List<VehiculoEntity> validos, DateTime hoy) {
    if (validos.isEmpty) {
      return null;
    }
    final int suma = validos.fold<int>(0, (int s, VehiculoEntity v) => s + vehiculoKmAnual(v, hoy: hoy)!);
    return (suma / validos.length).round();
  }
}
