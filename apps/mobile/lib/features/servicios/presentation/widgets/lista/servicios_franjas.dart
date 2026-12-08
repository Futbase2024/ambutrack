import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Franja horaria en la que se agrupan los servicios del día
enum FranjaServicio {
  manana('Mañana'),
  tarde('Tarde'),
  noche('Noche'),
  sinHora('Sin hora');

  const FranjaServicio(this.titulo);

  final String titulo;

  /// Mañana < 14:00 ≤ Tarde < 21:00 ≤ Noche
  static FranjaServicio de(TrasladoEntity t) {
    final DateTime? h = t.horaProgramada;
    if (h == null) return sinHora;
    if (h.hour < 14) return manana;
    return h.hour < 21 ? tarde : noche;
  }

  /// Agrupa respetando el orden de [traslados] y el de las franjas
  static Map<FranjaServicio, List<TrasladoEntity>> agrupar(List<TrasladoEntity> traslados) {
    final Map<FranjaServicio, List<TrasladoEntity>> grupos = <FranjaServicio, List<TrasladoEntity>>{
      for (final FranjaServicio f in FranjaServicio.values) f: <TrasladoEntity>[],
    };
    for (final TrasladoEntity t in traslados) {
      grupos[de(t)]!.add(t);
    }
    grupos.removeWhere((FranjaServicio _, List<TrasladoEntity> lista) => lista.isEmpty);
    return grupos;
  }
}
