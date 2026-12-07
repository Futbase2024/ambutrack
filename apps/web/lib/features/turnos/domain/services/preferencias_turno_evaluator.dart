import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Comprueba si asignar un turno a un empleado respeta sus preferencias.
///
/// Las preferencias no son obligatorias: el generador las usa para elegir
/// primero a quien las cumple y, si no hay nadie, asigna igualmente y avisa
/// con los motivos que devuelve [incumplimientos].
class PreferenciasTurnoEvaluator {
  const PreferenciasTurnoEvaluator._();

  static const List<String> _dias = <String>['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

  /// Preferencia activa de cada empleado, por id de `tpersonal`
  static Map<String, PreferenciaTurnoEntity> indexar(List<PreferenciaTurnoEntity>? preferencias) {
    return <String, PreferenciaTurnoEntity>{
      for (final PreferenciaTurnoEntity p in preferencias ?? const <PreferenciaTurnoEntity>[])
        if (p.activo && !p.vacia) p.personalId: p,
    };
  }

  /// Motivos por los que [turno] no respeta [pref] (vacío = la respeta).
  ///
  /// [turnosPersona] son los turnos que ya tiene el empleado (sin [turno]).
  static List<String> incumplimientos({
    required PreferenciaTurnoEntity? pref,
    required TurnoEntity turno,
    required List<TurnoEntity> turnosPersona,
  }) {
    if (pref == null) {
      return const <String>[];
    }
    final List<String> motivos = <String>[];
    final int dia = turno.fechaInicio.weekday;
    if (pref.diasSemanaPreferidos.isNotEmpty && !pref.diasSemanaPreferidos.contains(dia)) {
      motivos.add('el ${_dias[dia - 1]} no es uno de sus días preferidos');
    }
    final TipoTurno? tipo = pref.tipoTurnoPreferido;
    if (tipo != null && tipo != turno.tipoTurno) {
      motivos.add('prefiere el turno de ${tipo.nombre.toLowerCase()}');
    }
    final int? tope = pref.horasMaximasSemanales;
    if (tope != null) {
      final int horas = horasSemana(<TurnoEntity>[...turnosPersona, turno], turno.fechaInicio);
      if (horas > tope) {
        motivos.add('supera su tope de $tope h semanales ($horas h)');
      }
    }
    return motivos;
  }

  /// Horas (enteras) de los turnos que empiezan en la semana (lunes a domingo) de [fecha]
  static int horasSemana(List<TurnoEntity> turnos, DateTime fecha) {
    final DateTime lunes = DateTime(fecha.year, fecha.month, fecha.day).subtract(Duration(days: fecha.weekday - 1));
    final DateTime siguienteLunes = lunes.add(const Duration(days: 7));
    int minutos = 0;
    for (final TurnoEntity t in turnos) {
      if (!t.fechaInicio.isBefore(lunes) && t.fechaInicio.isBefore(siguienteLunes)) {
        minutos += t.fechaFin.difference(t.fechaInicio).inMinutes;
      }
    }
    return minutos ~/ 60;
  }
}
