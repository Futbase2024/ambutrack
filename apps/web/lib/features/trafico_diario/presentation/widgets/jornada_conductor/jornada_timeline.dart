import 'dart:math' as math;

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_resumen.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_timeline_partes.dart';
import 'package:material_ui/material_ui.dart';

typedef _Tramo = ({TrasladoEntity t, int? orden, DateTime inicio, DateTime fin});

/// Línea de tiempo del turno: banda del turno, fichaje, traslados (los que se
/// solapan bajan de carril; también cancelados, no realizados y anulados),
/// incidencias de servicio y la hora actual.
class JornadaTimeline extends StatelessWidget {
  const JornadaTimeline({
    required this.resumen,
    required this.ahora,
    required this.conflictos,
    required this.incidencias,
    required this.paciente,
    required this.onDetalle,
    super.key,
  });

  final JornadaConductorResumen resumen;
  final DateTime ahora;

  /// Ids de traslados con conflictos (borde rojo)
  final Set<String> conflictos;

  /// Incidencias de servicio del día (se pintan las de los traslados visibles)
  final List<IncidenciaTrasladoEntity> incidencias;
  final String Function(TrasladoEntity) paciente;
  final ValueChanged<TrasladoEntity> onDetalle;

  static const double _alturaCarril = 22;
  static const double _cabecera = 18;
  static const int _maxCarriles = 3;

  /// Vivos (con su número) y cancelados (sin número), por hora de inicio
  List<JornadaBarra> _barras() {
    final List<_Tramo> tramos = <_Tramo>[
      for (int i = 0; i < resumen.traslados.length; i++) ?_tramo(resumen.traslados[i], i + 1),
      for (final TrasladoEntity t in resumen.cancelados) ?_tramo(t, null),
    ]..sort((_Tramo x, _Tramo y) => x.inicio.compareTo(y.inicio));
    final List<JornadaBarra> r = <JornadaBarra>[];
    final List<DateTime> finCarril = <DateTime>[];
    for (final (:TrasladoEntity t, :int? orden, inicio: DateTime a, fin: DateTime b) in tramos) {
      int carril = finCarril.indexWhere((DateTime f) => !a.isBefore(f));
      if (carril == -1) {
        carril = math.min(finCarril.length, _maxCarriles - 1);
        if (carril == finCarril.length) {
          finCarril.add(b);
        }
      }
      finCarril[carril] = b;
      r.add(JornadaBarra(traslado: t, inicio: a, fin: b, carril: carril, orden: orden));
    }
    return r;
  }

  _Tramo? _tramo(TrasladoEntity t, int? orden) {
    final DateTime? inicio = resumen.inicio(t);
    final DateTime? fin = resumen.fin(t);
    return inicio == null || fin == null ? null : (t: t, orden: orden, inicio: inicio, fin: fin);
  }

  (DateTime, DateTime) _rango(List<JornadaBarra> barras) {
    final DateTime dia = resumen.recurso.inicio ?? barras.firstOrNull?.inicio ?? ahora;
    final List<DateTime> puntos = <DateTime>[
      ?resumen.recurso.inicio,
      ?resumen.recurso.fin,
      ?resumen.recurso.fichaje?.entrada.toLocal(),
      for (final JornadaBarra b in barras) ...<DateTime>[b.inicio, b.fin],
    ];
    if (puntos.isEmpty) {
      return (DateTime(dia.year, dia.month, dia.day, 7), DateTime(dia.year, dia.month, dia.day, 15));
    }
    puntos.sort();
    final DateTime a = puntos.first;
    final DateTime b = puntos.last;
    final DateTime desde = DateTime(a.year, a.month, a.day, a.hour);
    DateTime hasta = DateTime(b.year, b.month, b.day, b.hour);
    if (hasta.isBefore(b)) {
      hasta = hasta.add(const Duration(hours: 1));
    }
    if (hasta.difference(desde).inHours < 4) {
      hasta = desde.add(const Duration(hours: 4));
    }
    return (desde, hasta);
  }

  @override
  Widget build(BuildContext context) {
    final List<JornadaBarra> barras = _barras();
    final (DateTime, DateTime) rango = _rango(barras);
    final int carriles = math.max(1, barras.fold<int>(0, (int m, JornadaBarra b) => math.max(m, b.carril + 1)));
    return SizedBox(
      height: _cabecera + carriles * _alturaCarril + 14,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final double minutos = rango.$2.difference(rango.$1).inMinutes.toDouble();
          double x(DateTime d) => (d.difference(rango.$1).inMinutes / minutos * c.maxWidth).clamp(0, c.maxWidth);
          return Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              if (resumen.recurso.inicio != null && resumen.recurso.fin != null)
                Positioned(
                  left: x(resumen.recurso.inicio!),
                  width: x(resumen.recurso.fin!) - x(resumen.recurso.inicio!),
                  top: _cabecera,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ..._horas(rango, x),
              if (resumen.recurso.fichaje != null)
                JornadaTimelineMarca(x: x(resumen.recurso.fichaje!.entrada.toLocal()), color: AppColors.success, texto: 'Fichaje'),
              for (final JornadaBarra b in barras)
                Positioned(
                  left: x(b.inicio),
                  width: math.max(18, x(b.fin) - x(b.inicio)),
                  top: _cabecera + 4 + b.carril * _alturaCarril,
                  height: _alturaCarril - 4,
                  child: JornadaTimelineBarra(
                    barra: b,
                    conflicto: conflictos.contains(b.traslado.id),
                    paciente: paciente(b.traslado),
                    onTap: () => onDetalle(b.traslado),
                  ),
                ),
              ..._incidencias(barras, x),
              if (!ahora.isBefore(rango.$1) && ahora.isBefore(rango.$2))
                JornadaTimelineMarca(x: x(ahora), color: AppColors.emergency, texto: 'Ahora'),
            ],
          );
        },
      ),
    );
  }

  /// Marcas de incidencia sobre la barra de su traslado, a la hora del reporte
  List<Widget> _incidencias(List<JornadaBarra> barras, double Function(DateTime) x) {
    final Map<String, JornadaBarra> porId = <String, JornadaBarra>{
      for (final JornadaBarra b in barras) b.traslado.id: b,
    };
    return <Widget>[
      for (final IncidenciaTrasladoEntity i in incidencias)
        if (porId[i.trasladoId] case final JornadaBarra b)
          Positioned(
            left: x(i.fechaReporte.toLocal()) - 8,
            top: _cabecera + b.carril * _alturaCarril - 4,
            child: JornadaTimelineIncidencia(incidencia: i, onTap: () => onDetalle(b.traslado)),
          ),
    ];
  }

  List<Widget> _horas((DateTime, DateTime) rango, double Function(DateTime) x) {
    final int total = rango.$2.difference(rango.$1).inHours;
    final int paso = total > 12 ? 2 : 1;
    return <Widget>[
      for (int h = 0; h <= total; h += paso)
        Positioned(
          left: x(rango.$1.add(Duration(hours: h))),
          top: 0,
          bottom: 0,
          child: FractionalTranslation(
            translation: Offset(h == 0 ? 0 : (h == total ? -1 : -0.5), 0),
            child: Column(
              children: <Widget>[
                Text(
                  JornadaFormat.hhmm(rango.$1.add(Duration(hours: h))),
                  style: const TextStyle(fontSize: 10, color: AppColors.gray500),
                ),
                const Expanded(child: VerticalDivider(width: 1, thickness: 1, color: AppColors.gray200)),
              ],
            ),
          ),
        ),
    ];
  }
}
