import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Hora de salida declarada al cerrar turno (olvido de fichaje) y su revisión
/// por coordinación (null = sin revisar aún)
class SalidaDeclarada extends Equatable {
  const SalidaDeclarada({required this.hora, this.estado});

  final DateTime hora;
  final EstadoSalidaDeclarada? estado;

  bool get rechazada => estado == EstadoSalidaDeclarada.rechazada;

  @override
  List<Object?> get props => <Object?>[hora, estado];
}

/// Entrada y salida reales de un turno (salida null = sin cerrar).
/// Si se declaró la salida por olvido de fichaje, [salida] es la declarada,
/// salvo que coordinación la rechace: entonces cuenta la hora del cierre
class FichajeTurno extends Equatable {
  const FichajeTurno({
    required this.entrada,
    this.salida,
    this.declarada,
    this.vehiculoMatricula,
    this.companeroNombre,
  });

  final DateTime entrada;
  final DateTime? salida;
  final SalidaDeclarada? declarada;

  /// Vehículo y compañero con los que se inició el turno (si se registró)
  final String? vehiculoMatricula;
  final String? companeroNombre;

  /// La salida mostrada es la declarada (no rechazada)
  bool get salidaDeclarada => declarada != null && !declarada!.rechazada;

  Duration? get duracion {
    final DateTime? s = salida;
    return s?.difference(entrada);
  }

  @override
  List<Object?> get props => <Object?>[entrada, salida, declarada, vehiculoMatricula, companeroNombre];
}

/// Periodo sin trabajar por un motivo (baja, asuntos propios, vacaciones...)
/// con fechas a 00:00 local, ambas inclusive
class PeriodoAusencia extends Equatable {
  const PeriodoAusencia({required this.desde, required this.hasta, required this.motivo, this.pendiente = false});

  final DateTime desde;
  final DateTime hasta;
  final String motivo;

  /// Solicitud aún sin aprobar (no es un motivo definitivo)
  final bool pendiente;

  bool contiene(DateTime dia) => !dia.isBefore(desde) && !dia.isAfter(hasta);

  @override
  List<Object?> get props => <Object?>[desde, hasta, motivo, pendiente];
}

/// Margen para aceptar una entrada fichada antes de la hora de inicio
const Duration margenEntradaAnticipada = Duration(hours: 3);

/// Asocia a cada turno (por id) la primera entrada fichada dentro de su franja
/// y la salida que la sigue. [inicios] (id del fichaje de entrada → inicio de
/// turno) aporta vehículo, compañero y la salida declarada, que sustituye a la
/// hora del fichaje de salida si coordinación no la rechazó
Map<String, FichajeTurno> emparejarFichajes(
  List<TurnoEntity> turnos,
  List<RegistroHorarioEntity> registros, {
  Map<String, InicioTurnoEntity> inicios = const <String, InicioTurnoEntity>{},
}) {
  final List<RegistroHorarioEntity> orden = registros.where((RegistroHorarioEntity r) => r.activo).toList()
    ..sort((RegistroHorarioEntity a, RegistroHorarioEntity b) => a.fechaHora.compareTo(b.fechaHora));
  final List<FichajeTurno> pares = <FichajeTurno>[];
  for (int i = 0; i < orden.length; i++) {
    if (orden[i].tipo.toLowerCase() != 'entrada') {
      continue;
    }
    final RegistroHorarioEntity? siguiente = i + 1 < orden.length ? orden[i + 1] : null;
    final DateTime? fichada =
        siguiente != null && siguiente.tipo.toLowerCase() == 'salida' ? siguiente.fechaHora.toLocal() : null;
    final InicioTurnoEntity? inicio = inicios[orden[i].id];
    final SalidaDeclarada? declarada = salidaDeclaradaDe(inicio);
    final bool usarDeclarada = declarada != null && !declarada.rechazada;
    pares.add(FichajeTurno(
      entrada: orden[i].fechaHora.toLocal(),
      salida: usarDeclarada ? declarada.hora.toLocal() : fichada,
      declarada: declarada,
      vehiculoMatricula: inicio?.vehiculoMatricula,
      companeroNombre: inicio?.companeroNombre,
    ));
  }
  final Map<String, FichajeTurno> porTurno = <String, FichajeTurno>{};
  final List<bool> usado = List<bool>.filled(pares.length, false);
  for (final TurnoEntity t in turnos) {
    final DateTime desde = t.inicioReal.subtract(margenEntradaAnticipada);
    for (int i = 0; i < pares.length; i++) {
      final FichajeTurno p = pares[i];
      if (!usado[i] && !p.entrada.isBefore(desde) && p.entrada.isBefore(t.finReal)) {
        porTurno[t.id] = p;
        usado[i] = true;
        break;
      }
    }
  }
  return porTurno;
}

/// Inicios de turno por id de su fichaje de entrada
Map<String, InicioTurnoEntity> iniciosPorEntrada(List<InicioTurnoEntity> inicios) => <String, InicioTurnoEntity>{
      for (final InicioTurnoEntity i in inicios)
        if (i.registroEntradaId case final String id) id: i,
    };

/// Salida declarada al cerrar el turno (olvido de fichaje) o null
SalidaDeclarada? salidaDeclaradaDe(InicioTurnoEntity? inicio) {
  final DateTime? hora = inicio?.horaSalidaDeclarada;
  return hora == null ? null : SalidaDeclarada(hora: hora, estado: inicio?.salidaEstado);
}

/// Turnos ya terminados sin ningún fichaje de entrada asociado
Set<String> turnosSinFichaje(List<TurnoEntity> turnos, Map<String, FichajeTurno> fichajes, DateTime ahora) =>
    <String>{
      for (final TurnoEntity t in turnos)
        if (t.finReal.isBefore(ahora) && !fichajes.containsKey(t.id)) t.id,
    };

/// Ausencias y vacaciones aprobadas convertidas en periodos con su motivo
List<PeriodoAusencia> periodosAusencia({
  required List<AusenciaEntity> ausencias,
  required List<VacacionesEntity> vacaciones,
  required List<TipoAusenciaEntity> tipos,
}) {
  final Map<String, String> nombres = <String, String>{
    for (final TipoAusenciaEntity t in tipos) t.id: t.nombre,
  };
  return <PeriodoAusencia>[
    for (final AusenciaEntity a in ausencias)
      if (a.activo && a.isAprobada)
        PeriodoAusencia(
          desde: _fecha(a.fechaInicio),
          hasta: _fecha(a.fechaFin),
          motivo: nombres[a.idTipoAusencia] ?? 'Ausencia',
        ),
    for (final AusenciaEntity a in ausencias)
      if (a.activo && a.isPendiente)
        PeriodoAusencia(
          desde: _fecha(a.fechaInicio),
          hasta: _fecha(a.fechaFin),
          motivo: nombres[a.idTipoAusencia] ?? 'Ausencia',
          pendiente: true,
        ),
    for (final VacacionesEntity v in vacaciones)
      if (v.activo && v.estado.toLowerCase() == 'aprobada')
        PeriodoAusencia(desde: _fecha(v.fechaInicio), hasta: _fecha(v.fechaFin), motivo: 'Vacaciones'),
    for (final VacacionesEntity v in vacaciones)
      if (v.activo && v.estado.toLowerCase() == 'pendiente')
        PeriodoAusencia(
          desde: _fecha(v.fechaInicio),
          hasta: _fecha(v.fechaFin),
          motivo: 'Vacaciones',
          pendiente: true,
        ),
  ];
}

/// Motivo de ausencia aprobada del [dia] (00:00 local) o null si no hay ninguno
String? motivoAusenciaEn(List<PeriodoAusencia> periodos, DateTime dia) => _motivoEn(periodos, dia, pendiente: false);

/// Motivo de una solicitud aún sin aprobar que cubre el [dia], o null
String? solicitudPendienteEn(List<PeriodoAusencia> periodos, DateTime dia) =>
    _motivoEn(periodos, dia, pendiente: true);

String? _motivoEn(List<PeriodoAusencia> periodos, DateTime dia, {required bool pendiente}) {
  for (final PeriodoAusencia p in periodos) {
    if (p.pendiente == pendiente && p.contiene(dia)) {
      return p.motivo;
    }
  }
  return null;
}

/// Las fechas de ausencia se guardan como día (00:00 UTC): se toma el día tal cual
DateTime _fecha(DateTime d) => DateTime(d.year, d.month, d.day);

/// Horas del periodo: planificadas, fichadas y diferencia en los turnos cerrados
class ResumenHoras extends Equatable {
  const ResumenHoras({
    required this.planificadas,
    required this.reales,
    required this.diferencia,
    required this.turnos,
    required this.turnosCerrados,
  });

  /// Suma de la duración de todos los turnos del periodo
  final Duration planificadas;

  /// Suma de entrada → salida de los turnos con fichaje cerrado
  final Duration reales;

  /// Reales − planificadas, solo de los turnos con fichaje cerrado
  final Duration diferencia;
  final int turnos;
  final int turnosCerrados;

  @override
  List<Object?> get props => <Object?>[planificadas, reales, diferencia, turnos, turnosCerrados];
}

ResumenHoras resumenHoras(List<TurnoEntity> turnos, Map<String, FichajeTurno> fichajes) {
  Duration planificadas = Duration.zero;
  Duration reales = Duration.zero;
  Duration diferencia = Duration.zero;
  int cerrados = 0;
  for (final TurnoEntity t in turnos) {
    final Duration plan = t.finReal.difference(t.inicioReal);
    planificadas += plan;
    final Duration? real = fichajes[t.id]?.duracion;
    if (real != null) {
      reales += real;
      diferencia += real - plan;
      cerrados++;
    }
  }
  return ResumenHoras(
    planificadas: planificadas,
    reales: reales,
    diferencia: diferencia,
    turnos: turnos.length,
    turnosCerrados: cerrados,
  );
}
