import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/candidato_evaluado.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';

/// Evalúa qué conductores de turno encajan mejor con unos traslados.
///
/// - No apto: el paciente necesita camilla y el vehículo no la lleva, o el
///   vehículo tiene la ITS caducada/desfavorable (salvo admin, que lo ve con aviso)
/// - Con avisos: fuera de su turno o se solapa con otro traslado suyo
/// - A favor: ya lleva la ida/vuelta del paciente, acaba el traslado anterior
///   en la localidad de recogida, poca carga ese día
class EvaluadorCandidatos {
  EvaluadorCandidatos({
    required this.objetivos,
    required this.traslados,
    String Function(TrasladoEntity t)? localidadOrigen,
    String Function(TrasladoEntity t)? localidadDestino,
    this.duracionPorDefecto = const Duration(minutes: 45),
    this.vehiculosBloqueadosIts = const <String>{},
    this.puedeForzarIts = false,
  }) : _locOrigen = localidadOrigen ?? _sinLocalidad,
       _locDestino = localidadDestino ?? _sinLocalidad,
       _idsObjetivo = <String>{for (final TrasladoEntity t in objetivos) t.id};

  /// Traslados que se van a asignar
  final List<TrasladoEntity> objetivos;

  /// Todos los traslados del día
  final List<TrasladoEntity> traslados;

  final Duration duracionPorDefecto;

  /// Vehículos con la ITS caducada o desfavorable (no asignables)
  final Set<String> vehiculosBloqueadosIts;

  /// Administración puede forzar la asignación de un vehículo con la ITS bloqueante
  final bool puedeForzarIts;
  final String Function(TrasladoEntity t) _locOrigen;
  final String Function(TrasladoEntity t) _locDestino;
  final Set<String> _idsObjetivo;

  static const int _margenContinuidadMin = 90;

  static String _sinLocalidad(TrasladoEntity t) => '';

  static String hhmm(DateTime? d) =>
      d == null ? '--:--' : '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  bool get _requiereCamilla => objetivos.any((TrasladoEntity t) => t.requiereCamilla ?? false);

  Duration duracion(TrasladoEntity t) {
    final int? min = t.duracionEstimadaMinutos;
    return min != null && min > 0 ? Duration(minutes: min) : duracionPorDefecto;
  }

  EvaluacionAsignacion evaluar(List<RecursoTurno> recursos) {
    final List<CandidatoEvaluado> lista = recursos.map(_evaluarRecurso).toList();
    _marcarMejorDisponible(lista);
    lista.sort(_comparar);
    return EvaluacionAsignacion(
      candidatos: lista,
      avisosGenerales: _avisosGenerales(),
      parejaSugerida: _parejaSugerida(),
    );
  }

  static int _comparar(CandidatoEvaluado a, CandidatoEvaluado b) {
    final int n = a.nivel.index.compareTo(b.nivel.index);
    if (n != 0) {
      return n;
    }
    final int p = b.puntuacion.compareTo(a.puntuacion);
    return p != 0 ? p : a.recurso.nombreConductor.compareTo(b.recurso.nombreConductor);
  }

  /// Si nadie destaca, el mejor disponible pasa a recomendado
  void _marcarMejorDisponible(List<CandidatoEvaluado> lista) {
    if (lista.any((CandidatoEvaluado c) => c.nivel == NivelCandidato.recomendado)) {
      return;
    }
    final List<CandidatoEvaluado> disp =
        lista.where((CandidatoEvaluado c) => c.nivel == NivelCandidato.disponible).toList()..sort(_comparar);
    if (disp.isEmpty) {
      return;
    }
    final CandidatoEvaluado c = disp.first;
    lista[lista.indexOf(c)] = CandidatoEvaluado(
      recurso: c.recurso,
      nivel: NivelCandidato.recomendado,
      puntuacion: c.puntuacion,
      asignados: c.asignados,
      aFavor: <String>[...c.aFavor, if (c.aFavor.isEmpty) 'Mejor hueco disponible'],
      avisos: c.avisos,
      esActual: c.esActual,
      forzarIts: c.forzarIts,
    );
  }

  /// Traslados activos del conductor, sin los que se van a asignar, por hora
  List<TrasladoEntity> _asignadosDe(String idConductor) {
    return traslados.where((TrasladoEntity t) {
      final GrupoPlanificacion g = GrupoPlanificacion.of(t);
      return t.idConductor == idConductor &&
          !_idsObjetivo.contains(t.id) &&
          g != GrupoPlanificacion.cancelados &&
          g != GrupoPlanificacion.finalizados;
    }).toList()..sort(_porHora);
  }

  static int _porHora(TrasladoEntity a, TrasladoEntity b) =>
      (a.horaProgramada ?? DateTime(0)).compareTo(b.horaProgramada ?? DateTime(0));

  CandidatoEvaluado _evaluarRecurso(RecursoTurno r) {
    final List<TrasladoEntity> asignados = _asignadosDe(r.idConductor);
    final List<String> avisos = <String>[..._avisosTurno(r), ..._avisosSolape(asignados), ..._avisosIts(r)];
    final List<String> aFavor = <String>[];
    int puntos = 0;

    final TrasladoEntity? pareja = _parejaEn(asignados);
    if (pareja != null) {
      final String tipo = (pareja.tipoTraslado ?? '').toLowerCase();
      aFavor.add('Lleva la $tipo de este paciente (${hhmm(pareja.horaProgramada?.toLocal())})');
      puntos += 50;
    }
    final String? continuidad = _continuidad(asignados);
    if (continuidad != null) {
      aFavor.add(continuidad);
      puntos += 30;
    }
    if (asignados.isEmpty) {
      aFavor.add('Sin traslados hoy');
      puntos += 10;
    }
    puntos -= asignados.length * 5;

    final String? bloqueo = _bloqueo(r);
    return CandidatoEvaluado(
      recurso: r,
      nivel: _nivel(bloqueo: bloqueo, avisos: avisos, destaca: pareja != null || continuidad != null),
      puntuacion: puntos,
      asignados: asignados,
      aFavor: aFavor,
      avisos: avisos,
      bloqueo: bloqueo,
      forzarIts: _itsBloqueada(r) && puedeForzarIts,
      esActual: objetivos.isNotEmpty && objetivos.every((TrasladoEntity t) => t.idConductor == r.idConductor),
    );
  }

  bool _itsBloqueada(RecursoTurno r) => vehiculosBloqueadosIts.contains(r.idVehiculo);

  static String _textoIts(RecursoTurno r) =>
      'No asignable (ITS): el vehículo ${r.matricula} tiene la ITS caducada o desfavorable';

  /// Motivo que impide asignar (vehículo sin camilla, ITS bloqueante) o null
  String? _bloqueo(RecursoTurno r) {
    if (_requiereCamilla && r.sinCamilla) {
      return 'El vehículo ${r.matricula} no lleva camilla';
    }
    return _itsBloqueada(r) && !puedeForzarIts ? _textoIts(r) : null;
  }

  /// Administración ve la ITS bloqueante como aviso (puede forzar la asignación)
  List<String> _avisosIts(RecursoTurno r) => _itsBloqueada(r) && puedeForzarIts
      ? <String>['${_textoIts(r)} (administración puede forzarlo)']
      : const <String>[];

  static NivelCandidato _nivel({required String? bloqueo, required List<String> avisos, required bool destaca}) {
    if (bloqueo != null) {
      return NivelCandidato.noApto;
    }
    if (avisos.isNotEmpty) {
      return NivelCandidato.conAvisos;
    }
    return destaca ? NivelCandidato.recomendado : NivelCandidato.disponible;
  }

  List<String> _avisosTurno(RecursoTurno r) {
    final bool fuera = objetivos.any((TrasladoEntity t) {
      final DateTime? h = t.horaProgramada?.toLocal();
      return h != null && !r.cubre(h);
    });
    if (!fuera) {
      return const <String>[];
    }
    return <String>['Fuera de su turno (${hhmm(r.inicio)}–${hhmm(r.fin)})'];
  }

  bool _solapan(TrasladoEntity a, TrasladoEntity b) {
    final DateTime? ha = a.horaProgramada;
    final DateTime? hb = b.horaProgramada;
    if (ha == null || hb == null) {
      return false;
    }
    return ha.isBefore(hb.add(duracion(b))) && hb.isBefore(ha.add(duracion(a)));
  }

  List<String> _avisosSolape(List<TrasladoEntity> asignados) {
    final List<String> avisos = <String>[];
    for (final TrasladoEntity a in asignados) {
      if (objetivos.any((TrasladoEntity o) => _solapan(o, a))) {
        final String loc = _locOrigen(a);
        final String donde = loc.isEmpty ? '' : ' ($loc)';
        avisos.add('Se solapa con su traslado de las ${hhmm(a.horaProgramada?.toLocal())}$donde');
      }
    }
    return avisos;
  }

  bool _esPareja(TrasladoEntity a, TrasladoEntity b) =>
      a.id != b.id &&
      (a.idServicio ?? a.idServicioRecurrente) != null &&
      (a.tipoTraslado ?? '').toLowerCase() != (b.tipoTraslado ?? '').toLowerCase() &&
      PlanificacionAnalisis.clavePar(a) == PlanificacionAnalisis.clavePar(b);

  TrasladoEntity? _parejaEn(List<TrasladoEntity> lista) {
    for (final TrasladoEntity a in lista) {
      if (objetivos.any((TrasladoEntity o) => _esPareja(o, a))) {
        return a;
      }
    }
    return null;
  }

  /// El traslado anterior acaba en la localidad donde se recoge al paciente
  String? _continuidad(List<TrasladoEntity> asignados) {
    for (final TrasladoEntity o in objetivos) {
      final DateTime? h = o.horaProgramada;
      final String recogida = _locOrigen(o);
      if (h == null || recogida.isEmpty) {
        continue;
      }
      for (final TrasladoEntity a in asignados.reversed) {
        final DateTime? ha = a.horaProgramada;
        if (ha == null || !ha.isBefore(h)) {
          continue;
        }
        final DateTime fin = ha.add(duracion(a));
        final int hueco = h.difference(fin).inMinutes;
        if (hueco >= 0 && hueco <= _margenContinuidadMin && _locDestino(a) == recogida) {
          return 'Termina en $recogida a las ${hhmm(fin.toLocal())}';
        }
        break;
      }
    }
    return null;
  }

  List<String> _avisosGenerales() {
    for (int i = 0; i < objetivos.length; i++) {
      for (int j = i + 1; j < objetivos.length; j++) {
        if (_solapan(objetivos[i], objetivos[j]) && !_esPareja(objetivos[i], objetivos[j])) {
          return const <String>['Algunos de los traslados seleccionados se solapan entre sí'];
        }
      }
    }
    return const <String>[];
  }

  TrasladoEntity? _parejaSugerida() {
    if (objetivos.length != 1) {
      return null;
    }
    for (final TrasladoEntity t in traslados) {
      if (_esPareja(objetivos.first, t) &&
          t.idConductor == null &&
          GrupoPlanificacion.of(t) == GrupoPlanificacion.sinAsignar) {
        return t;
      }
    }
    return null;
  }
}
