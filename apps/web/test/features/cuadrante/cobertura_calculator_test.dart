import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_calculator.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:flutter_test/flutter_test.dart';

/// Martes 01/12/2026
final DateTime _martes = DateTime(2026, 12);

DotacionEntity _dotacion(
  String id,
  String nombre,
  int unidades, {
  String base = 'b1',
  String? plantilla,
  bool finDeSemana = false,
}) {
  return DotacionEntity(
    id: id,
    nombre: nombre,
    baseId: base,
    tipoVehiculoId: 'tv',
    plantillaTurnoId: plantilla,
    cantidadUnidades: unidades,
    fechaInicio: DateTime(2025),
    aplicaSabado: finDeSemana,
    aplicaDomingo: finDeSemana,
    createdAt: DateTime(2025),
    updatedAt: DateTime(2025),
  );
}

TurnoEntity _turno(
  String id,
  DateTime dia,
  TipoTurno tipo, {
  String? dotacion,
  String? base,
  String? horaInicio,
  bool activo = true,
}) {
  final String hi = horaInicio ?? tipo.horaInicio;
  final int h = int.parse(hi.split(':').first);
  return TurnoEntity(
    id: id,
    idPersonal: 'p-$id',
    nombrePersonal: 'PERSONA $id',
    tipoTurno: tipo,
    fechaInicio: DateTime(dia.year, dia.month, dia.day, h),
    fechaFin: DateTime(dia.year, dia.month, dia.day, h + 8),
    horaInicio: hi,
    horaFin: tipo.horaFin.isEmpty ? '22:00' : tipo.horaFin,
    idDotacion: dotacion,
    idBase: base,
    activo: activo,
  );
}

const PlantillaTurnoEntity _plantillaNoche = PlantillaTurnoEntity(
  id: 'pl-n',
  nombre: 'Turno Noche',
  tipoTurno: TipoTurno.noche,
  horaInicio: '23:00',
  horaFin: '07:00',
);

void main() {
  final List<DotacionEntity> dotaciones = <DotacionEntity>[
    _dotacion('m', 'Turno de Mañana HUPR', 4),
    _dotacion('t', 'Turno de Tarde HUPR', 2),
    _dotacion('n', 'Guardia', 2, plantilla: 'pl-n', finDeSemana: true),
    _dotacion('m2', 'DCCU - MAÑANA', 1, base: 'b2'),
  ];

  CoberturaPeriodo calcular(List<TurnoEntity> turnos, {DateTime? hasta}) => CoberturaCalculator.calcular(
        CoberturaInput(
          desde: _martes,
          hasta: hasta ?? _martes,
          turnos: turnos,
          dotaciones: dotaciones,
          plantillas: const <PlantillaTurnoEntity>[_plantillaNoche],
        ),
      );

  group('CoberturaCalculator', () {
    test('la franja sale de la plantilla o, si no hay, del nombre', () {
      final CoberturaPeriodo p = calcular(<TurnoEntity>[]);
      expect(p.franjas['n'], TipoTurno.noche);
      expect(p.franjas['m'], TipoTurno.manana);
      expect(p.franjas['t'], TipoTurno.tarde);
      expect(p.franjas['m2'], TipoTurno.manana);
    });

    test('un día sin turnos es "sin planificar", no crítico', () {
      final CoberturaDia dia = calcular(<TurnoEntity>[]).dias.single;
      expect(dia.total, const CoberturaCelda(requerido: 9));
      expect(dia.nivel, NivelCobertura.sinPlanificar);
    });

    test('cuenta turnos con dotación e infiere los que no la tienen', () {
      final CoberturaDia dia = calcular(<TurnoEntity>[
        _turno('1', _martes, TipoTurno.manana, dotacion: 'm'),
        // Sin dotación, base b1 + mañana → solo encaja "Turno de Mañana HUPR"
        _turno('2', _martes, TipoTurno.manana, base: 'b1'),
        // Personalizado a las 17:00 sin base → tarde; única dotación de tarde
        _turno('3', _martes, TipoTurno.personalizado, horaInicio: '17:00'),
        // Mañana sin base: ambigua entre HUPR y DCCU → sin dotación
        _turno('4', _martes, TipoTurno.manana),
        // Inactivo: no cuenta
        _turno('5', _martes, TipoTurno.manana, dotacion: 'm', activo: false),
      ]).dias.single;

      expect(dia.dotacion('m'), const CoberturaCelda(requerido: 4, programado: 2));
      expect(dia.dotacion('t'), const CoberturaCelda(requerido: 2, programado: 1));
      expect(dia.turnosSinDotacion.map((TurnoEntity t) => t.id), <String>['4']);
      expect(dia.franja(TipoTurno.manana), const CoberturaCelda(requerido: 5, programado: 2));
      expect(dia.nivel, NivelCobertura.critico);
    });

    test('respeta los días en que aplica cada dotación', () {
      final CoberturaPeriodo p = calcular(<TurnoEntity>[], hasta: DateTime(2026, 12, 6));
      final CoberturaDia sabado = p.dia(DateTime(2026, 12, 5))!;
      expect(sabado.total.requerido, 2); // solo la guardia de noche
      expect(p.dias, hasLength(6));
    });

    test('niveles por porcentaje', () {
      expect(const CoberturaCelda(requerido: 10, programado: 4).nivel(), NivelCobertura.critico);
      expect(const CoberturaCelda(requerido: 10, programado: 6).nivel(), NivelCobertura.bajo);
      expect(const CoberturaCelda(requerido: 10, programado: 9).nivel(), NivelCobertura.cubierto);
      expect(const CoberturaCelda(requerido: 10, programado: 11).nivel(), NivelCobertura.exceso);
      expect(const CoberturaCelda().nivel(), NivelCobertura.sinNecesidad);
      expect(const CoberturaCelda(requerido: 10, programado: 11).faltan, 0);
    });

    test('el filtro por dotación oculta el resto y los turnos sin dotación', () {
      final CoberturaPeriodo p = CoberturaCalculator.calcular(
        CoberturaInput(
          desde: _martes,
          hasta: _martes,
          turnos: <TurnoEntity>[_turno('4', _martes, TipoTurno.manana)],
          dotaciones: dotaciones,
          dotacionId: 'm',
        ),
      );
      expect(p.dotaciones.map((DotacionEntity d) => d.id), <String>['m']);
      expect(p.turnosSinDotacion, 0);
    });
  });
}
