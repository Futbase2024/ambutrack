import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/sugeridor_rutas.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/capa_rutas_guardadas.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Vista del mapa por vehículo (filtros Asignados / En curso): un color por conductor,
/// su recorrido del día con las paradas numeradas y la leyenda de colores.
class MapaPorVehiculo {
  MapaPorVehiculo(List<TrasladoEntity> todos) : colores = _asignarColores(todos);

  /// Color de cada conductor; se calcula con todos los del día para que no cambie al filtrar
  final Map<String, Color> colores;

  Color? colorDe(TrasladoEntity t) => t.idConductor == null ? null : colores[t.idConductor];

  static Map<String, Color> _asignarColores(List<TrasladoEntity> todos) {
    final List<String> ids = <String>{
      for (final TrasladoEntity t in todos)
        if (t.idConductor != null) t.idConductor!,
    }.toList()
      ..sort();
    return <String, Color>{
      for (int i = 0; i < ids.length; i++) ids[i]: coloresRutaMapa[i % coloresRutaMapa.length],
    };
  }

  /// Recorrido de cada conductor: las rutas compartidas en su orden y el resto por hora
  /// (recogida y luego destino de cada traslado)
  List<RutaGuardadaMapa> rutas(List<TrasladoEntity> visibles, PuntoTraslado punto) {
    final Map<String, int> inicioRuta = <String, int>{};
    for (final TrasladoEntity t in visibles.where((TrasladoEntity t) => t.enRutaCompartida)) {
      final int m = _minuto(t);
      inicioRuta.update(t.idConductor ?? '', (int v) => m < v ? m : v, ifAbsent: () => m);
    }
    final Map<String, List<(int, int, LatLng)>> paradas = <String, List<(int, int, LatLng)>>{};
    for (final TrasladoEntity t in visibles) {
      final String? c = t.idConductor;
      final LatLng? o = punto(t, origen: true);
      final LatLng? d = punto(t, origen: false);
      if (c == null || o == null || d == null) {
        continue;
      }
      final List<(int, int, LatLng)> lista = paradas.putIfAbsent(c, () => <(int, int, LatLng)>[]);
      if (t.enRutaCompartida) {
        lista.addAll(<(int, int, LatLng)>[(inicioRuta[c]!, t.rutaOrdenRecogida!, o), (inicioRuta[c]!, t.rutaOrdenEntrega!, d)]);
      } else {
        lista.addAll(<(int, int, LatLng)>[(_minuto(t), 0, o), (_minuto(t), 1, d)]);
      }
    }
    return <RutaGuardadaMapa>[
      for (final MapEntry<String, List<(int, int, LatLng)>> e in paradas.entries)
        RutaGuardadaMapa(
          conductor: e.key,
          color: colores[e.key] ?? AppColors.primary,
          puntos: (e.value..sort(_porHora)).map(((int, int, LatLng) p) => p.$3).toList(),
        ),
    ];
  }

  /// Una línea por vehículo de los [visibles]: color, matrícula · conductor y nº de traslados
  List<(Color, String, int)> leyenda(List<TrasladoEntity> visibles, PlanificarTrasladoValores valores) {
    final Map<String, List<TrasladoEntity>> porConductor = <String, List<TrasladoEntity>>{};
    for (final TrasladoEntity t in visibles.where((TrasladoEntity t) => t.idConductor != null)) {
      porConductor.putIfAbsent(t.idConductor!, () => <TrasladoEntity>[]).add(t);
    }
    return <(Color, String, int)>[
      for (final MapEntry<String, List<TrasladoEntity>> e in porConductor.entries)
        (
          colores[e.key] ?? AppColors.primary,
          <String>[valores.matricula(e.value.first), valores.conductor(e.value.first)]
              .where((String s) => s.trim().isNotEmpty)
              .join(' · '),
          e.value.length,
        ),
    ]..sort(((Color, String, int) a, (Color, String, int) b) => a.$2.compareTo(b.$2));
  }

  static int _porHora((int, int, LatLng) a, (int, int, LatLng) b) {
    final int c = a.$1.compareTo(b.$1);
    return c != 0 ? c : a.$2.compareTo(b.$2);
  }

  static int _minuto(TrasladoEntity t) {
    final DateTime? h = t.horaProgramada?.toLocal();
    return h == null ? 0 : h.hour * 60 + h.minute;
  }
}

/// Leyenda de vehículos del mapa: color, matrícula · conductor y cuántos traslados lleva
class LeyendaVehiculosMapa extends StatelessWidget {
  const LeyendaVehiculosMapa({required this.vehiculos, super.key});

  final List<(Color, String, int)> vehiculos;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 320, maxHeight: 220),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.gray200),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final (Color color, String texto, int n) in vehiculos)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(width: 14, height: 4, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        texto.isEmpty ? 'Sin datos del vehículo' : texto,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray800),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('($n)', style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
