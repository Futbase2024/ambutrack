import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_calculator.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sábado 05/12/2026
final DateTime _sabado = DateTime(2026, 12, 5);

/// Martes 08/12/2026 (festivo)
final DateTime _festivo = DateTime(2026, 12, 8);

PlantillaTurnoEntity _plantilla(String id, String inicio, String fin) =>
    PlantillaTurnoEntity(id: id, nombre: id, tipoTurno: TipoTurno.personalizado, horaInicio: inicio, horaFin: fin);

final List<PlantillaTurnoEntity> _plantillas = <PlantillaTurnoEntity>[
  _plantilla('pl-diario', '07:00', '15:00'),
  _plantilla('pl-m', '07:00', '16:00'),
  _plantilla('pl-t', '13:00', '22:00'),
  _plantilla('pl-n', '22:00', '07:00'),
];

/// [dias]: 1 = lunes … 7 = domingo
DotacionEntity _dotacion(String id, String plantilla, {Set<int> dias = const <int>{}, bool festivos = false}) {
  return DotacionEntity(
    id: id,
    nombre: id,
    baseId: 'b1',
    tipoVehiculoId: 'tv',
    plantillaTurnoId: plantilla,
    cantidadUnidades: 2,
    fechaInicio: DateTime(2025),
    aplicaLunes: dias.contains(1),
    aplicaMartes: dias.contains(2),
    aplicaMiercoles: dias.contains(3),
    aplicaJueves: dias.contains(4),
    aplicaViernes: dias.contains(5),
    aplicaSabado: dias.contains(6),
    aplicaDomingo: dias.contains(7),
    aplicaFestivos: festivos,
    createdAt: DateTime(2025),
    updatedAt: DateTime(2025),
  );
}

TurnoEntity _turno(String id, DateTime dia, String inicio, String fin, {String? dotacion}) {
  final int hi = int.parse(inicio.split(':').first);
  final int hf = int.parse(fin.split(':').first);
  return TurnoEntity(
    id: id,
    idPersonal: 'p-$id',
    nombrePersonal: 'PERSONA $id',
    tipoTurno: TipoTurno.personalizado,
    fechaInicio: DateTime(dia.year, dia.month, dia.day, hi),
    fechaFin: DateTime(dia.year, dia.month, dia.day + (hf <= hi ? 1 : 0), hf),
    horaInicio: inicio,
    horaFin: fin,
    idDotacion: dotacion,
    idBase: 'b1',
  );
}

void main() {
  final List<DotacionEntity> dotaciones = <DotacionEntity>[
    _dotacion('diario', 'pl-diario', dias: <int>{1, 2, 3, 4, 5}),
    _dotacion('sab-m', 'pl-m', dias: <int>{6}),
    _dotacion('sab-t', 'pl-t', dias: <int>{6}),
    _dotacion('sab-n', 'pl-n', dias: <int>{6}),
    _dotacion('fes-m', 'pl-m', festivos: true),
    _dotacion('fes-t', 'pl-t', festivos: true),
    _dotacion('fes-n', 'pl-n', festivos: true),
  ];

  CoberturaDia calcular(DateTime dia, List<TurnoEntity> turnos) => CoberturaCalculator.calcular(
        CoberturaInput(
          desde: dia,
          hasta: dia,
          turnos: turnos,
          dotaciones: dotaciones,
          plantillas: _plantillas,
          festivos: <ExcepcionFestivoEntity>[
            ExcepcionFestivoEntity(
              id: 'f1',
              nombre: 'INMACULADA',
              fecha: _festivo,
              tipo: ExcepcionFestivoEntity.tipoFestivo,
              activo: true,
              createdAt: DateTime(2025),
              updatedAt: DateTime(2025),
            ),
          ],
        ),
      ).dias.single;

  Map<String, int> programado(CoberturaDia d) => <String, int>{
        for (final CoberturaDotacionDia c in d.dotaciones) c.dotacion.id: c.celda.programado,
      };

  group('Cobertura de guardias', () {
    test('un turno largo cuenta en todas las franjas que cubre entero', () {
      final CoberturaDia dia = calcular(_sabado, <TurnoEntity>[
        _turno('a', _sabado, '07:00', '16:00'),
        _turno('b', _sabado, '07:00', '22:00'),
        _turno('c', _sabado, '13:00', '22:00'),
        _turno('d', _sabado, '13:00', '07:00'),
        _turno('e', _sabado, '22:00', '07:00'),
      ]);
      expect(programado(dia), <String, int>{'sab-m': 2, 'sab-t': 3, 'sab-n': 2});
      expect(dia.turnosSinDotacion, isEmpty);
    });

    test('en festivo solo piden personal las dotaciones marcadas como festivo', () {
      final CoberturaDia dia = calcular(_festivo, <TurnoEntity>[]);
      expect(dia.festivo, 'INMACULADA');
      expect(programado(dia).keys, unorderedEquals(<String>['fes-m', 'fes-t', 'fes-n']));
    });

    test('un turno con dotación de diario cuenta en la de festivo ese día', () {
      final CoberturaDia dia = calcular(_festivo, <TurnoEntity>[
        _turno('a', _festivo, '07:00', '16:00', dotacion: 'diario'),
      ]);
      expect(programado(dia)['fes-m'], 1);
      expect(dia.turnosSinDotacion, isEmpty);
    });

    test('IntervaloHorario pasa la medianoche', () {
      final IntervaloHorario noche = IntervaloHorario.de('22:00', '07:00')!;
      expect(IntervaloHorario.de('13:00', '07:00')!.contiene(noche), isTrue);
      expect(IntervaloHorario.de('07:00', '22:00')!.contiene(noche), isFalse);
      expect(IntervaloHorario.de('07:00:00', '07:00:00')!.contiene(noche), isTrue);
    });
  });
}
