import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';

/// Urgencia de un traslado sin conductor según lo que falta para su hora
enum UrgenciaTraslado {
  ninguna,

  /// Faltan menos de 2 horas
  proxima,

  /// Faltan menos de 1 hora (o ya ha pasado)
  critica,
}

/// Grupo de estados de los indicadores de la planificación
enum GrupoPlanificacion {
  sinAsignar('Sin asignar'),
  asignados('Asignados'),
  enCurso('En curso'),
  finalizados('Finalizados'),
  cancelados('Cancelados');

  const GrupoPlanificacion(this.label);

  final String label;

  static GrupoPlanificacion of(TrasladoEntity t) {
    switch (t.estado) {
      case 'finalizado':
        return finalizados;
      case 'cancelado':
      case 'no_realizado':
      case 'anulado':
      case 'suspendido':
        return cancelados;
      case 'recibido_conductor':
      case 'en_origen':
      case 'saliendo_origen':
      case 'en_transito':
      case 'en_destino':
        return enCurso;
      default:
        return t.idConductor == null ? sinAsignar : asignados;
    }
  }
}

/// Análisis de los traslados del día: urgencias, conflictos y pares
/// ida/vuelta. No depende de la interfaz (se prueba con tests unitarios).
class PlanificacionAnalisis {
  PlanificacionAnalisis({
    required List<TrasladoEntity> traslados,
    required List<RecursoTurno> recursos,
    required DateTime ahora,
    this.duracionPorDefecto = const Duration(minutes: 45),
  }) : _ahora = ahora {
    _recursos = <String, RecursoTurno>{for (final RecursoTurno r in recursos) r.idConductor: r};
    _calcularPares(traslados);
    _calcularConflictos(traslados);
    for (final TrasladoEntity t in traslados) {
      final GrupoPlanificacion g = GrupoPlanificacion.of(t);
      conteo[g] = (conteo[g] ?? 0) + 1;
      if (urgencia(t) != UrgenciaTraslado.ninguna) {
        urgentes.add(t.id);
      }
    }
  }

  final DateTime _ahora;

  /// Duración supuesta de un traslado sin duración estimada
  final Duration duracionPorDefecto;

  late final Map<String, RecursoTurno> _recursos;

  /// Traslado → su pareja (ida ↔ vuelta del mismo servicio y día)
  final Map<String, TrasladoEntity> pareja = <String, TrasladoEntity>{};

  /// Traslado → avisos (solapes, fuera de turno, vehículo sin camilla…)
  final Map<String, List<String>> conflictos = <String, List<String>>{};

  /// Traslados sin conductor a menos de 2 h
  final Set<String> urgentes = <String>{};

  final Map<GrupoPlanificacion, int> conteo = <GrupoPlanificacion, int>{};

  int get totalConflictos => conflictos.length;

  RecursoTurno? recurso(String? idConductor) => idConductor == null ? null : _recursos[idConductor];

  UrgenciaTraslado urgencia(TrasladoEntity t) {
    final DateTime? h = t.horaProgramada?.toLocal();
    final DateTime? f = t.fecha;
    if (h == null || f == null || GrupoPlanificacion.of(t) != GrupoPlanificacion.sinAsignar) {
      return UrgenciaTraslado.ninguna;
    }
    // hora_programada llega solo como hora (con la fecha de hoy): se combina con el día del traslado
    final DateTime hora = DateTime(f.year, f.month, f.day, h.hour, h.minute);
    final int minutos = hora.difference(_ahora).inMinutes;
    // Al revisar días pasados no se marca todo en rojo: solo lo de las últimas 12 h
    if (minutos < -12 * 60) {
      return UrgenciaTraslado.ninguna;
    }
    if (minutos < 60) {
      return UrgenciaTraslado.critica;
    }
    return minutos < 120 ? UrgenciaTraslado.proxima : UrgenciaTraslado.ninguna;
  }

  static String clavePar(TrasladoEntity t) {
    final DateTime? f = t.fecha;
    final String dia = f == null ? '' : '${f.year}-${f.month}-${f.day}';
    return '${t.idServicio ?? t.idServicioRecurrente ?? ''}|${t.idPaciente ?? ''}|$dia';
  }

  void _calcularPares(List<TrasladoEntity> traslados) {
    final Map<String, List<TrasladoEntity>> grupos = <String, List<TrasladoEntity>>{};
    for (final TrasladoEntity t in traslados) {
      if ((t.idServicio ?? t.idServicioRecurrente) != null) {
        grupos.putIfAbsent(clavePar(t), () => <TrasladoEntity>[]).add(t);
      }
    }
    for (final List<TrasladoEntity> g in grupos.values) {
      final Iterable<TrasladoEntity> idas = g.where(
        (TrasladoEntity t) => (t.tipoTraslado ?? '').toLowerCase() == 'ida',
      );
      final Iterable<TrasladoEntity> vueltas = g.where(
        (TrasladoEntity t) => (t.tipoTraslado ?? '').toLowerCase() == 'vuelta',
      );
      if (idas.length == 1 && vueltas.length == 1) {
        pareja[idas.first.id] = vueltas.first;
        pareja[vueltas.first.id] = idas.first;
      }
    }
  }

  void _aviso(String id, String texto) {
    final List<String> avisos = conflictos.putIfAbsent(id, () => <String>[]);
    if (!avisos.contains(texto)) {
      avisos.add(texto);
    }
  }

  void _calcularConflictos(List<TrasladoEntity> traslados) {
    final Map<String, List<TrasladoEntity>> porConductor = <String, List<TrasladoEntity>>{};
    for (final TrasladoEntity t in traslados) {
      final GrupoPlanificacion g = GrupoPlanificacion.of(t);
      if (t.idConductor == null || g == GrupoPlanificacion.cancelados || g == GrupoPlanificacion.finalizados) {
        continue;
      }
      porConductor.putIfAbsent(t.idConductor!, () => <TrasladoEntity>[]).add(t);
      _avisosRecurso(t);
    }
    for (final List<TrasladoEntity> lista in porConductor.values) {
      _avisosSolape(lista);
    }
  }

  void _avisosRecurso(TrasladoEntity t) {
    final RecursoTurno? r = _recursos[t.idConductor];
    if (r == null) {
      return;
    }
    if ((t.requiereCamilla ?? false) && r.sinCamilla) {
      _aviso(t.id, 'Necesita camilla y el vehículo ${r.matricula} no tiene');
    }
    final DateTime? hora = t.horaProgramada?.toLocal();
    if (hora != null && !r.cubre(hora)) {
      _aviso(t.id, 'Fuera del turno del conductor');
    }
  }

  Duration _duracion(TrasladoEntity t) {
    final int? min = t.duracionEstimadaMinutos;
    return min != null && min > 0 ? Duration(minutes: min) : duracionPorDefecto;
  }

  void _avisosSolape(List<TrasladoEntity> lista) {
    final List<TrasladoEntity> conHora = lista.where((TrasladoEntity t) => t.horaProgramada != null).toList()
      ..sort((TrasladoEntity a, TrasladoEntity b) => a.horaProgramada!.compareTo(b.horaProgramada!));
    for (int i = 0; i + 1 < conHora.length; i++) {
      final TrasladoEntity a = conHora[i];
      final TrasladoEntity b = conHora[i + 1];
      if (a.horaProgramada!.add(_duracion(a)).isAfter(b.horaProgramada!)) {
        _aviso(a.id, 'Se solapa con otro traslado del mismo conductor');
        _aviso(b.id, 'Se solapa con otro traslado del mismo conductor');
      }
    }
  }
}
