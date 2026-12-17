import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/bloc/servicios_state.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_state.dart';

/// Servicios activos cargados (vacío mientras carga)
List<ServicioEntity> serviciosCargados(ServiciosState s) => s.maybeWhen(
  loaded: (List<ServicioEntity> servicios, String q, int? y, String? e, bool r, ServicioEntity? sel, bool d) =>
      servicios,
  orElse: () => const <ServicioEntity>[],
);

/// Traslados del [dia] (y del contrato, si hay) y relación traslado → servicio.
///
/// Rellena [serviciosPorTraslado] con todos los traslados cargados.
List<TrasladoEntity> trasladosDelDia({
  required TraficoDiarioState state,
  required List<ServicioEntity> servicios,
  required DateTime dia,
  required Map<String, ServicioEntity> serviciosPorTraslado,
  String contratoId = '',
}) {
  final List<TrasladoEntity> todos = state.maybeWhen(
    loaded: (List<TrasladoEntity> t, String q, String? e, String? c, bool r, bool g, DateTime? h, String? ea) => t,
    orElse: () => const <TrasladoEntity>[],
  );
  final Map<String, ServicioEntity> porId = <String, ServicioEntity>{
    for (final ServicioEntity s in servicios)
      if (s.id != null) s.id!: s,
  };
  serviciosPorTraslado
    ..clear()
    ..addAll(<String, ServicioEntity>{
      for (final TrasladoEntity t in todos)
        if (porId.containsKey(t.idServicio)) t.id: porId[t.idServicio]!,
    });
  return todos.where((TrasladoEntity t) {
    final DateTime? f = t.fecha;
    final bool delDia = f != null && f.year == dia.year && f.month == dia.month && f.day == dia.day;
    final String? contrato = t.contratoId ?? serviciosPorTraslado[t.id]?.contratoId;
    return delDia && (contratoId.isEmpty || contrato == contratoId);
  }).toList();
}
