import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_pdf/ambutrack_pdf.dart';
import 'package:intl/intl.dart';

import 'mi_cuadrante_agenda.dart';
import 'mi_cuadrante_jornada.dart';
import 'mi_cuadrante_state.dart';

const List<String> _diasCortos = <String>['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
final DateFormat _hora = DateFormat('HH:mm');

/// Registro de jornada (art. 34.9 ET) del mes de [mes] con los datos que ya
/// tiene Mi cuadrante: una fila por día con la primera entrada, la última
/// salida, las horas fichadas y las observaciones (ausencias, salidas
/// declaradas, turnos sin fichaje)
RegistroJornadaData registroJornadaDelMes({
  required MiCuadranteState state,
  required DateTime mes,
  required TPersonalEntity personal,
  required EmpresaParte empresa,
}) {
  final Map<DateTime, List<TurnoEntity>> porDia = state.porDia;
  final List<FilaRegistroJornada> filas = <FilaRegistroJornada>[];
  Duration fichado = Duration.zero;
  for (DateTime d = DateTime(mes.year, mes.month); d.month == mes.month; d = DateTime(d.year, d.month, d.day + 1)) {
    final List<TurnoEntity> turnos = porDia[d] ?? const <TurnoEntity>[];
    final List<FichajeTurno> fichajes = <FichajeTurno>[
      for (final TurnoEntity t in turnos)
        if (state.fichajes[t.id] case final FichajeTurno f) f,
    ];
    final Duration horas =
        fichajes.fold(Duration.zero, (Duration acc, FichajeTurno f) => acc + (f.duracion ?? Duration.zero));
    fichado += horas;
    final DateTime? salida = fichajes.isEmpty ? null : fichajes.last.salida;
    filas.add(
      FilaRegistroJornada(
        dia: '${_diasCortos[d.weekday - 1]} ${d.day.toString().padLeft(2, '0')}',
        entrada: fichajes.isEmpty ? '' : _hora.format(fichajes.first.entrada),
        salida: salida == null ? '' : _hora.format(salida),
        horas: horas == Duration.zero ? '' : formatoDuracion(horas),
        observaciones: _observaciones(state, d, turnos, fichajes),
        festivo: state.esDiaDeGuardia(d),
      ),
    );
  }
  final ResumenHoras resumen = resumenHoras(state.turnos, state.fichajes);
  final Duration extra = resumen.diferencia.isNegative ? Duration.zero : resumen.diferencia;
  return RegistroJornadaData(
    empresa: empresa,
    trabajador: personal.nombreCompleto.toUpperCase(),
    dni: personal.dni ?? '',
    categoria: (personal.categoria ?? '').toUpperCase(),
    periodo: DateFormat('MMMM yyyy', 'es_ES').format(mes).toUpperCase(),
    filas: filas,
    totalHoras: formatoDuracion(fichado),
    totalPlanificado: formatoDuracion(resumen.planificadas),
    horasExtra: formatoDuracion(extra),
  );
}

String _observaciones(MiCuadranteState state, DateTime dia, List<TurnoEntity> turnos, List<FichajeTurno> fichajes) {
  final List<String> obs = <String>[
    if (turnos.isEmpty && state.motivoDe(dia) != null) state.motivoDe(dia)!.toUpperCase(),
    if (turnos.isEmpty && state.motivoDe(dia) == null && state.festivoDe(dia) != null) 'FESTIVO',
    for (final FichajeTurno f in fichajes)
      if (f.declarada case final SalidaDeclarada s)
        'Salida declarada ${_hora.format(s.hora.toLocal())} (${s.estado?.label.toLowerCase() ?? 'pendiente'})',
    for (final TurnoEntity t in turnos)
      if (state.sinFichaje.contains(t.id)) 'Turno ${t.horaInicio}–${t.horaFin} sin fichaje',
  ];
  return obs.join(' · ');
}
