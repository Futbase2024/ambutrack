import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:uuid/uuid.dart';

/// Cómo repetir un turno: rango de fechas, días de la semana y festivos
class OpcionesRepeticion {
  const OpcionesRepeticion({
    required this.desde,
    required this.hasta,
    this.diasSemana = laborables,
    this.saltarFestivos = true,
  });

  /// Rango por defecto: desde hoy (o el día 1 si el mes aún no ha empezado)
  /// hasta el último día del mes del turno, de lunes a viernes
  factory OpcionesRepeticion.porDefecto(TurnoEntity origen, DateTime hoy) {
    final DateTime o = origen.fechaInicio.toLocal();
    final DateTime inicioMes = DateTime(o.year, o.month);
    final DateTime h = DateTime(hoy.year, hoy.month, hoy.day);
    return OpcionesRepeticion(
      desde: h.isAfter(inicioMes) ? h : inicioMes,
      hasta: DateTime(o.year, o.month + 1, 0),
    );
  }

  /// Lunes a viernes (DateTime.monday = 1 … DateTime.friday = 5)
  static const Set<int> laborables = <int>{1, 2, 3, 4, 5};

  /// Rango máximo para no crear cientos de turnos por error
  static const int maxDias = 92;

  final DateTime desde;
  final DateTime hasta;

  /// Días de la semana en que se repite (1 = lunes … 7 = domingo)
  final Set<int> diasSemana;
  final bool saltarFestivos;

  /// null si las opciones son válidas; si no, el motivo
  String? get error {
    if (diasSemana.isEmpty) {
      return 'Elige al menos un día de la semana';
    }
    if (hasta.isBefore(desde)) {
      return 'La fecha "hasta" es anterior a "desde"';
    }
    if (hasta.difference(desde).inDays >= maxDias) {
      return 'El rango no puede superar $maxDias días';
    }
    return null;
  }
}

/// Resultado de planificar la repetición de un turno
class PlanRepeticion {
  const PlanRepeticion({
    required this.turnos,
    required this.festivos,
    required this.ocupados,
    required this.ausencias,
    required this.sinVehiculo,
  });

  /// Turnos a crear (uno por día libre)
  final List<TurnoEntity> turnos;

  /// Festivos omitidos ("08/12 Inmaculada Concepción")
  final List<String> festivos;

  /// Días omitidos porque la persona ya tiene turno
  final int ocupados;

  /// Días omitidos por ausencia o vacaciones aprobadas
  final int ausencias;

  /// Turnos que se crean sin vehículo porque ese día ya lo lleva otra persona
  final int sinVehiculo;
}

/// Repite un turno en los días elegidos de un rango, saltando (si se pide)
/// festivos y siempre días ocupados o con ausencia de la persona.
abstract final class RepetirTurno {
  static PlanRepeticion planificar({
    required TurnoEntity origen,
    required OpcionesRepeticion opciones,
    required List<ExcepcionFestivoEntity> festivos,
    required List<TurnoEntity> turnosRango,
    required List<PeriodoIndisponibilidad> ausencias,
  }) {
    final List<TurnoEntity> nuevos = <TurnoEntity>[];
    final List<String> festivosOmitidos = <String>[];
    int ocupados = 0;
    int conAusencia = 0;
    int sinVehiculo = 0;

    for (final DateTime dia in _dias(origen, opciones)) {
      final String? festivo = opciones.saltarFestivos ? festivoEn(dia, festivos) : null;
      if (festivo != null) {
        festivosOmitidos.add('${_dd(dia.day)}/${_dd(dia.month)} $festivo');
      } else if (_conAusencia(origen.idPersonal, dia, ausencias)) {
        conAusencia++;
      } else if (_conTurno(origen.idPersonal, dia, turnosRango)) {
        ocupados++;
      } else {
        final TurnoEntity nuevo = copiaEn(origen, dia, turnosRango);
        if (origen.idVehiculo != null && nuevo.idVehiculo == null) {
          sinVehiculo++;
        }
        nuevos.add(nuevo);
      }
    }

    return PlanRepeticion(
      turnos: nuevos,
      festivos: festivosOmitidos,
      ocupados: ocupados,
      ausencias: conAusencia,
      sinVehiculo: sinVehiculo,
    );
  }

  /// Copia de [origen] en [dia]; sin vehículo si otra persona ya lo lleva a esa hora
  static TurnoEntity copiaEn(TurnoEntity origen, DateTime dia, List<TurnoEntity> turnosDia) {
    final TurnoFechas f = TurnoFechas.de(dia, origen.horaInicio, origen.horaFin);
    final String? vehiculo = origen.idVehiculo;
    final bool vehiculoOcupado = vehiculo != null &&
        turnosDia.any(
          (TurnoEntity t) =>
              t.activo &&
              t.idPersonal != origen.idPersonal &&
              t.idVehiculo == vehiculo &&
              t.inicioReal.isBefore(f.fin.toLocal()) &&
              t.finReal.isAfter(f.inicio.toLocal()),
        );
    return TurnoEntity(
      id: const Uuid().v4(),
      idPersonal: origen.idPersonal,
      nombrePersonal: origen.nombrePersonal,
      tipoTurno: origen.tipoTurno,
      fechaInicio: f.inicio,
      fechaFin: f.fin,
      horaInicio: origen.horaInicio,
      horaFin: origen.horaFin,
      idContrato: origen.idContrato,
      idBase: origen.idBase,
      categoriaPersonal: origen.categoriaPersonal,
      idVehiculo: vehiculoOcupado ? null : vehiculo,
      idDotacion: origen.idDotacion,
      idPuesto: origen.idPuesto,
      observaciones: origen.observaciones,
    );
  }

  /// Días del rango en los días de la semana elegidos, sin el propio día de origen
  static Iterable<DateTime> _dias(TurnoEntity origen, OpcionesRepeticion o) sync* {
    final DateTime diaOrigen = _soloFecha(origen.fechaInicio.toLocal());
    final DateTime fin = _soloFecha(o.hasta);
    // Por calendario (no sumando 24 h) para no desfasarse en el cambio de hora
    for (DateTime d = _soloFecha(o.desde); !d.isAfter(fin); d = DateTime(d.year, d.month, d.day + 1)) {
      if (d != diaOrigen && o.diasSemana.contains(d.weekday)) {
        yield d;
      }
    }
  }

  /// Nombre del festivo activo que aplica en [dia] (null si no es festivo)
  static String? festivoEn(DateTime dia, List<ExcepcionFestivoEntity> festivos) {
    for (final ExcepcionFestivoEntity f in festivos) {
      if (f.esFestivoActivo && f.aplicaEn(dia)) {
        return f.nombre;
      }
    }
    return null;
  }

  static bool _conAusencia(String idPersonal, DateTime dia, List<PeriodoIndisponibilidad> ausencias) =>
      ausencias.any((PeriodoIndisponibilidad p) => p.idPersonal == idPersonal && p.contieneDia(dia));

  static bool _conTurno(String idPersonal, DateTime dia, List<TurnoEntity> turnos) =>
      turnos.any((TurnoEntity t) => t.activo && t.idPersonal == idPersonal && _empiezaEn(t, dia));

  static bool _empiezaEn(TurnoEntity t, DateTime dia) => _soloFecha(t.fechaInicio.toLocal()) == dia;

  static DateTime _soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _dd(int n) => n.toString().padLeft(2, '0');
}
