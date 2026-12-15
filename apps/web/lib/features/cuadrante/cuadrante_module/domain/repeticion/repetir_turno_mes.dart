import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:uuid/uuid.dart';

/// Resultado de planificar la repetición de un turno en su mes
class PlanRepeticionMes {
  const PlanRepeticionMes({
    required this.turnos,
    required this.festivos,
    required this.ocupados,
    required this.ausencias,
    required this.sinVehiculo,
  });

  /// Turnos a crear (uno por día laborable libre)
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

/// Repite un turno en los días laborables (lunes a viernes, sin festivos)
/// de su mes, desde la fecha indicada y saltando días ocupados o con ausencia.
abstract final class RepetirTurnoMes {
  static PlanRepeticionMes planificar({
    required TurnoEntity origen,
    required DateTime desde,
    required List<ExcepcionFestivoEntity> festivos,
    required List<TurnoEntity> turnosMes,
    required List<PeriodoIndisponibilidad> ausencias,
  }) {
    final DateTime o = _soloFecha(origen.fechaInicio.toLocal());
    final DateTime primero = _soloFecha(desde);
    final int ultimoDia = DateTime(o.year, o.month + 1, 0).day;
    final List<TurnoEntity> nuevos = <TurnoEntity>[];
    final List<String> festivosOmitidos = <String>[];
    int ocupados = 0;
    int conAusencia = 0;
    int sinVehiculo = 0;

    for (final DateTime dia in _laborables(o, primero, ultimoDia)) {
      final String? festivo = _festivo(dia, festivos);
      if (festivo != null) {
        festivosOmitidos.add('${_dd(dia.day)}/${_dd(dia.month)} $festivo');
      } else if (_conAusencia(origen.idPersonal, dia, ausencias)) {
        conAusencia++;
      } else if (_conTurno(origen.idPersonal, dia, turnosMes)) {
        ocupados++;
      } else {
        final TurnoEntity nuevo = copiaEn(origen, dia, turnosMes);
        if (origen.idVehiculo != null && nuevo.idVehiculo == null) {
          sinVehiculo++;
        }
        nuevos.add(nuevo);
      }
    }

    return PlanRepeticionMes(
      turnos: nuevos,
      festivos: festivosOmitidos,
      ocupados: ocupados,
      ausencias: conAusencia,
      sinVehiculo: sinVehiculo,
    );
  }

  /// Copia de [origen] en [dia]; sin vehículo si otra persona ya lo lleva a esa hora
  static TurnoEntity copiaEn(TurnoEntity origen, DateTime dia, List<TurnoEntity> turnosMes) {
    final TurnoFechas f = TurnoFechas.de(dia, origen.horaInicio, origen.horaFin);
    final String? vehiculo = origen.idVehiculo;
    final bool vehiculoOcupado = vehiculo != null &&
        turnosMes.any(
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
      observaciones: origen.observaciones,
    );
  }

  /// Lunes a viernes del mes de [o] desde [primero], sin el propio día de origen
  static Iterable<DateTime> _laborables(DateTime o, DateTime primero, int ultimoDia) sync* {
    for (int d = 1; d <= ultimoDia; d++) {
      final DateTime dia = DateTime(o.year, o.month, d);
      if (dia != o && !dia.isBefore(primero) && dia.weekday <= DateTime.friday) {
        yield dia;
      }
    }
  }

  static String? _festivo(DateTime dia, List<ExcepcionFestivoEntity> festivos) {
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
