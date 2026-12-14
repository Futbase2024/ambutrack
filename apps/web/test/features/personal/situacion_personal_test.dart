import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/situacion_personal.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _t = DateTime(2026, 12, 14);

PersonalEntity _persona({bool activo = true, DateTime? finContrato}) => PersonalEntity(
  id: 'p1',
  nombre: 'JOSE',
  apellidos: 'BARBA',
  activo: activo,
  fechaFinContrato: finContrato,
  createdAt: _t,
);

AusenciaEntity _ausencia(EstadoAusencia estado, {String tipo = 'baja', String persona = 'p1', DateTime? fin}) =>
    AusenciaEntity(
      id: '$tipo-$estado',
      idPersonal: persona,
      idTipoAusencia: tipo,
      fechaInicio: DateTime(2026, 12, 2),
      fechaFin: fin ?? DateTime(2026, 12, 20),
      estado: estado,
      activo: true,
      createdAt: _t,
      updatedAt: _t,
    );

TipoAusenciaEntity _tipo(String id, String nombre) => TipoAusenciaEntity(
  id: id,
  nombre: nombre,
  requiereAprobacion: true,
  requiereDocumento: false,
  color: '#DC2626',
  activo: true,
  createdAt: _t,
  updatedAt: _t,
);

void main() {
  final Map<String, TipoAusenciaEntity> tipos = <String, TipoAusenciaEntity>{
    'baja': _tipo('baja', 'Baja Médica'),
    'vac': _tipo('vac', 'Vacaciones'),
  };

  group('SituacionPersonal.calcular', () {
    test('activo sin ausencias → disponible', () {
      final SituacionPersonal s = SituacionPersonal.calcular(_persona(), <AusenciaEntity>[], tipos);
      expect(s.tipo, TipoSituacion.disponible);
      expect(s.etiqueta, 'Disponible');
    });

    test('inactivo manda aunque tenga una ausencia', () {
      final SituacionPersonal s = SituacionPersonal.calcular(_persona(activo: false), <AusenciaEntity>[
        _ausencia(EstadoAusencia.aprobada),
      ], tipos);
      expect(s.tipo, TipoSituacion.inactivo);
    });

    test('ausencia aprobada → ausente con el nombre del motivo y la fecha de fin', () {
      final SituacionPersonal s = SituacionPersonal.calcular(_persona(), <AusenciaEntity>[
        _ausencia(EstadoAusencia.aprobada),
      ], tipos);
      expect(s.tipo, TipoSituacion.ausente);
      expect(s.etiqueta, 'Baja Médica');
      expect(s.hasta, DateTime(2026, 12, 20));
    });

    test('la aprobada gana a la pendiente', () {
      final SituacionPersonal s = SituacionPersonal.calcular(_persona(), <AusenciaEntity>[
        _ausencia(EstadoAusencia.pendiente, tipo: 'vac'),
        _ausencia(EstadoAusencia.aprobada),
      ], tipos);
      expect(s.tipo, TipoSituacion.ausente);
      expect(s.tipoAusencia?.nombre, 'Baja Médica');
    });

    test('solo pendiente → pendiente', () {
      final SituacionPersonal s = SituacionPersonal.calcular(_persona(), <AusenciaEntity>[
        _ausencia(EstadoAusencia.pendiente, tipo: 'vac'),
      ], tipos);
      expect(s.tipo, TipoSituacion.pendiente);
      expect(s.etiqueta, 'Vacaciones (pendiente)');
    });

    test('ignora las ausencias de otras personas', () {
      final SituacionPersonal s = SituacionPersonal.calcular(_persona(), <AusenciaEntity>[
        _ausencia(EstadoAusencia.aprobada, persona: 'otra'),
      ], tipos);
      expect(s.tipo, TipoSituacion.disponible);
    });
  });

  group('fin de contrato', () {
    test('sin fecha → no avisa', () {
      expect(SituacionPersonal.diasHastaFinContrato(_persona(), _t), isNull);
      expect(SituacionPersonal.contratoPorVencer(_persona(), _t), isFalse);
    });

    test('vence en 17 días → avisa', () {
      final PersonalEntity p = _persona(finContrato: DateTime(2026, 12, 31));
      expect(SituacionPersonal.diasHastaFinContrato(p, _t), 17);
      expect(SituacionPersonal.contratoPorVencer(p, _t), isTrue);
    });

    test('vencido → días negativos y avisa', () {
      final PersonalEntity p = _persona(finContrato: DateTime(2026, 11, 30));
      expect(SituacionPersonal.diasHastaFinContrato(p, _t), -14);
      expect(SituacionPersonal.contratoPorVencer(p, _t), isTrue);
    });

    test('lejano → no avisa', () {
      expect(SituacionPersonal.contratoPorVencer(_persona(finContrato: DateTime(2027, 6, 15)), _t), isFalse);
    });

    test('inactivo → no avisa', () {
      expect(
        SituacionPersonal.contratoPorVencer(_persona(activo: false, finContrato: DateTime(2026, 12, 20)), _t),
        isFalse,
      );
    });
  });

  group('baja hasta el alta', () {
    final AusenciaEntity indefinida = _ausencia(EstadoAusencia.aprobada, fin: AusenciaEntity.fechaFinIndefinida);

    test('se detecta por la fecha de fin marcada', () {
      expect(indefinida.finIndefinido, isTrue);
      expect(_ausencia(EstadoAusencia.aprobada).finIndefinido, isFalse);
    });

    test('muestra "Hasta el alta" en vez de la fecha', () {
      expect(indefinida.fechaFinTexto((DateTime d) => '${d.day}/${d.month}'), 'Hasta el alta');
      expect(_ausencia(EstadoAusencia.aprobada).fechaFinTexto((DateTime d) => '${d.day}/${d.month}'), '20/12');
    });

    test('cuenta los días transcurridos hasta hoy, no hasta 2099', () {
      final DateTime ahora = DateTime.now();
      final int esperado = DateTime(ahora.year, ahora.month, ahora.day).difference(DateTime(2026, 12, 2)).inDays + 1;
      expect(indefinida.diasAusencia, esperado < 1 ? 1 : esperado);
    });

    test('la persona sale como ausente', () {
      final SituacionPersonal s = SituacionPersonal.calcular(_persona(), <AusenciaEntity>[indefinida], tipos);
      expect(s.tipo, TipoSituacion.ausente);
      expect(s.ausencia?.finIndefinido, isTrue);
    });
  });
}
