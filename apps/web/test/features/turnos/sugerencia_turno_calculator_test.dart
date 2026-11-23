import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lunes 23/11/2026
final DateTime _dia = DateTime(2026, 11, 23);

TurnoEntity _turno(
  DateTime fecha,
  TipoTurno tipo, {
  String idPersonal = 'p1',
  String? vehiculo = 'v1',
  bool validado = true,
}) {
  final TurnoFechas f = TurnoFechas.de(fecha, tipo.horaInicio, tipo.horaFin);
  return TurnoEntity(
    id: '${fecha.toIso8601String()}-${tipo.name}-$idPersonal',
    idPersonal: idPersonal,
    nombrePersonal: 'TEST',
    tipoTurno: tipo,
    fechaInicio: f.inicio,
    fechaFin: f.fin,
    horaInicio: tipo.horaInicio,
    horaFin: tipo.horaFin,
    idBase: 'b1',
    idVehiculo: vehiculo,
    categoriaPersonal: 'TES',
    origen: validado ? OrigenTurno.cuadrante : OrigenTurno.app,
    validado: validado,
  );
}

void main() {
  group('SugerenciaTurnoCalculator', () {
    test('sin historial devuelve vacía', () {
      expect(SugerenciaTurnoCalculator.calcular(<TurnoEntity>[], _dia).vacio, isTrue);
    });

    test('elige la combinación más frecuente y el último turno si es distinto', () {
      final List<TurnoEntity> historial = <TurnoEntity>[
        _turno(_dia.subtract(const Duration(days: 3)), TipoTurno.manana),
        _turno(_dia.subtract(const Duration(days: 4)), TipoTurno.manana),
        _turno(_dia.subtract(const Duration(days: 5)), TipoTurno.manana),
        _turno(_dia.subtract(const Duration(days: 1)), TipoTurno.tarde),
      ];
      final SugerenciasTurno s = SugerenciaTurnoCalculator.calcular(historial, _dia);

      expect(s.habitual?.tipoTurno, TipoTurno.manana);
      expect(s.habitual?.veces, 3);
      expect(s.ultimo?.tipoTurno, TipoTurno.tarde);
      expect(s.total, 4);
    });

    test('prioriza el mismo día de la semana', () {
      final List<TurnoEntity> historial = <TurnoEntity>[
        // Lunes anteriores: noche
        _turno(_dia.subtract(const Duration(days: 7)), TipoTurno.noche),
        _turno(_dia.subtract(const Duration(days: 14)), TipoTurno.noche),
        // Resto de días: mañana (más veces, pero no en lunes)
        _turno(_dia.subtract(const Duration(days: 2)), TipoTurno.manana),
        _turno(_dia.subtract(const Duration(days: 3)), TipoTurno.manana),
        _turno(_dia.subtract(const Duration(days: 4)), TipoTurno.manana),
      ];
      final SugerenciasTurno s = SugerenciaTurnoCalculator.calcular(historial, _dia);

      expect(s.habitual?.tipoTurno, TipoTurno.noche);
    });

    test('ignora turnos futuros, del mismo día y pendientes de validar', () {
      final List<TurnoEntity> historial = <TurnoEntity>[
        _turno(_dia, TipoTurno.tarde),
        _turno(_dia.add(const Duration(days: 1)), TipoTurno.tarde),
        _turno(_dia.subtract(const Duration(days: 1)), TipoTurno.noche, validado: false),
        _turno(_dia.subtract(const Duration(days: 2)), TipoTurno.manana),
      ];
      final SugerenciasTurno s = SugerenciaTurnoCalculator.calcular(historial, _dia);

      expect(s.habitual?.tipoTurno, TipoTurno.manana);
      expect(s.ultimo, isNull);
      expect(s.total, 1);
    });

    test('detecta el vehículo ocupado por otra persona en horario solapado', () {
      final SugerenciaTurno habitual = SugerenciaTurno.desde(_turno(_dia, TipoTurno.manana));
      final List<TurnoEntity> delDia = <TurnoEntity>[_turno(_dia, TipoTurno.manana, idPersonal: 'p2')];
      final List<TurnoEntity> tarde = <TurnoEntity>[_turno(_dia, TipoTurno.tarde, idPersonal: 'p2')];

      expect(SugerenciaTurnoCalculator.vehiculoOcupado(habitual, _dia, 'p1', delDia), isTrue);
      expect(SugerenciaTurnoCalculator.vehiculoOcupado(habitual, _dia, 'p1', tarde), isFalse);
    });
  });

  group('TurnoFechas', () {
    test('noche termina al día siguiente', () {
      final TurnoFechas f = TurnoFechas.de(_dia, '23:00', '07:00');
      expect(f.fin.difference(f.inicio), const Duration(hours: 8));
      expect(f.inicio.toLocal().day, 23);
      expect(f.fin.toLocal().day, 24);
    });
  });
}
