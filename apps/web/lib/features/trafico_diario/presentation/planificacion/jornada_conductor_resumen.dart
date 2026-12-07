import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';

/// Traslados y cifras de la jornada de un conductor (sin interfaz)
class JornadaConductorResumen {
  JornadaConductorResumen._({
    required this.recurso,
    required this.traslados,
    required this.cancelados,
    required this.duracionPorDefecto,
  });

  /// Toma de [todos] los traslados del día los del conductor de [recurso]
  factory JornadaConductorResumen.desde({
    required RecursoTurno recurso,
    required List<TrasladoEntity> todos,
    Duration duracionPorDefecto = const Duration(minutes: 45),
  }) {
    final List<TrasladoEntity> suyos = todos.where((TrasladoEntity t) => t.idConductor == recurso.idConductor).toList()
      ..sort(
        (TrasladoEntity a, TrasladoEntity b) =>
            (a.horaProgramada ?? DateTime(2100)).compareTo(b.horaProgramada ?? DateTime(2100)),
      );
    bool cancelado(TrasladoEntity t) => GrupoPlanificacion.of(t) == GrupoPlanificacion.cancelados;
    return JornadaConductorResumen._(
      recurso: recurso,
      traslados: suyos.where((TrasladoEntity t) => !cancelado(t)).toList(),
      cancelados: suyos.where(cancelado).toList(),
      duracionPorDefecto: duracionPorDefecto,
    );
  }

  final RecursoTurno recurso;

  /// Traslados vivos del conductor, ordenados por hora
  final List<TrasladoEntity> traslados;

  /// Cancelados / no realizados (solo informativo)
  final List<TrasladoEntity> cancelados;
  final Duration duracionPorDefecto;

  int _contar(GrupoPlanificacion g) => traslados.where((TrasladoEntity t) => GrupoPlanificacion.of(t) == g).length;

  int get realizados => _contar(GrupoPlanificacion.finalizados);

  int get enCurso => _contar(GrupoPlanificacion.enCurso);

  int get pendientes => _contar(GrupoPlanificacion.asignados);

  /// Traslados que aún se pueden pasar a otro conductor
  List<TrasladoEntity> get reasignables =>
      traslados.where((TrasladoEntity t) => GrupoPlanificacion.of(t) == GrupoPlanificacion.asignados).toList();

  /// Inicio del traslado en la línea de tiempo (real si ya empezó)
  DateTime? inicio(TrasladoEntity t) =>
      (t.fechaRecibidoConductor ?? t.fechaEnOrigen ?? t.horaProgramada)?.toLocal();

  /// Fin del traslado (real si ha terminado; si no, estimado)
  DateTime? fin(TrasladoEntity t) {
    final DateTime? real = t.fechaFinalizado ?? t.fechaEnDestino;
    if (real != null) {
      return real.toLocal();
    }
    final int? min = t.duracionEstimadaMinutos;
    return horaProgramada(t)?.add(min != null && min > 0 ? Duration(minutes: min) : duracionPorDefecto);
  }

  static DateTime? horaProgramada(TrasladoEntity t) => t.horaProgramada?.toLocal();

  /// Minutos de diferencia entre la llegada al origen y la hora programada
  /// (positivo = tarde; null = aún no ha llegado)
  static int? retrasoRecogida(TrasladoEntity t) {
    final DateTime? llegada = t.fechaEnOrigen;
    final DateTime? hora = t.horaProgramada;
    if (llegada == null || hora == null) {
      return null;
    }
    return llegada.difference(hora).inMinutes;
  }

  /// Duración del turno (null = sin horario)
  Duration? get duracionTurno {
    final DateTime? a = recurso.inicio;
    final DateTime? b = recurso.fin;
    return a != null && b != null && b.isAfter(a) ? b.difference(a) : null;
  }

  /// Tiempo del turno ocupado por traslados (se recorta a los límites del turno
  /// y se funden los tramos solapados para no contarlos dos veces)
  Duration get ocupado {
    final List<(DateTime, DateTime)> tramos = <(DateTime, DateTime)>[
      for (final TrasladoEntity t in traslados)
        if (inicio(t) != null && fin(t) != null) (inicio(t)!, fin(t)!),
    ]..sort(((DateTime, DateTime) a, (DateTime, DateTime) b) => a.$1.compareTo(b.$1));
    final DateTime? limiteA = recurso.inicio;
    final DateTime? limiteB = recurso.fin;
    Duration total = Duration.zero;
    DateTime? cursor;
    for (final (DateTime, DateTime) tramo in tramos) {
      DateTime a = tramo.$1;
      DateTime b = tramo.$2;
      if (limiteA != null && a.isBefore(limiteA)) {
        a = limiteA;
      }
      if (limiteB != null && b.isAfter(limiteB)) {
        b = limiteB;
      }
      if (cursor != null && a.isBefore(cursor)) {
        a = cursor;
      }
      if (b.isAfter(a)) {
        total += b.difference(a);
        cursor = b;
      }
    }
    return total;
  }

  /// Tiempo libre del turno (null = sin horario)
  Duration? get libre {
    final Duration? turno = duracionTurno;
    if (turno == null) {
      return null;
    }
    final Duration resto = turno - ocupado;
    return resto.isNegative ? Duration.zero : resto;
  }

  /// Porcentaje del turno ocupado (0-100, entero)
  int? get ocupacion {
    final Duration? turno = duracionTurno;
    if (turno == null || turno.inMinutes == 0) {
      return null;
    }
    return (ocupado.inMinutes * 100 / turno.inMinutes).round().clamp(0, 100);
  }
}
