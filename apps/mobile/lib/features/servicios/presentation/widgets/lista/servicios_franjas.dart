import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import 'servicios_filtro.dart';

/// Sección en la que se agrupan los servicios del día
///
/// Los activos (pendientes y en curso) van por franja horaria; los cerrados
/// (finalizados, no realizados…) bajan todos a la sección final.
enum FranjaServicio {
  manana('Mañana'),
  tarde('Tarde'),
  noche('Noche'),
  sinHora('Sin hora'),
  finalizados('Finalizados');

  const FranjaServicio(this.titulo);

  final String titulo;

  /// Mañana < 14:00 ≤ Tarde < 21:00 ≤ Noche; cerrados → [finalizados]
  static FranjaServicio de(TrasladoEntity t) {
    if (!ServiciosFiltro.estaEnCurso(t)) return finalizados;
    final DateTime? h = t.horaProgramada;
    if (h == null) return sinHora;
    if (h.hour < 14) return manana;
    return h.hour < 21 ? tarde : noche;
  }

  /// Agrupa en el orden de las secciones
  ///
  /// [traslados] llega ordenado por hora ascendente: los activos lo conservan
  /// (el próximo arriba) y los finalizados se invierten (el más temprano abajo del todo).
  static Map<FranjaServicio, List<TrasladoEntity>> agrupar(List<TrasladoEntity> traslados) {
    final Map<FranjaServicio, List<TrasladoEntity>> grupos = <FranjaServicio, List<TrasladoEntity>>{
      for (final FranjaServicio f in FranjaServicio.values) f: <TrasladoEntity>[],
    };
    for (final TrasladoEntity t in traslados) {
      grupos[de(t)]!.add(t);
    }
    grupos[finalizados] = grupos[finalizados]!.reversed.toList();
    grupos.removeWhere((FranjaServicio _, List<TrasladoEntity> lista) => lista.isEmpty);
    return grupos;
  }
}
