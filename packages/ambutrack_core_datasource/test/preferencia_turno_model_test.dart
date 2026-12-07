import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_core_datasource/src/datasources/preferencias_turno/models/preferencia_turno_supabase_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lee una fila de la BD', () {
    final PreferenciaTurnoEntity e = PreferenciaTurnoSupabaseModel.fromJson(<String, dynamic>{
      'id': 'x',
      'personal_id': 'p1',
      'tipo_turno_preferido': 'noche',
      'dias_semana_preferidos': <int>[6, 7],
      'horas_maximas_semanales': 30,
      'observaciones': 'Estudia por las mañanas',
      'activo': true,
      'updated_at': '2026-12-03T10:00:00Z',
    }).toEntity();

    expect(e.tipoTurnoPreferido, TipoTurno.noche);
    expect(e.diasSemanaPreferidos, <int>[6, 7]);
    expect(e.horasMaximasSemanales, 30);
    expect(e.vacia, isFalse);
  });

  test('fila sin preferencias y tipo desconocido', () {
    final PreferenciaTurnoEntity e = PreferenciaTurnoSupabaseModel.fromJson(<String, dynamic>{
      'personal_id': 'p1',
      'tipo_turno_preferido': 'personalizado',
      'dias_semana_preferidos': null,
    }).toEntity();

    expect(e.tipoTurnoPreferido, isNull);
    expect(e.diasSemanaPreferidos, isEmpty);
    expect(e.vacia, isTrue);
  });

  test('al guardar ordena y quita días repetidos y vacía observaciones en blanco', () {
    const PreferenciaTurnoEntity e = PreferenciaTurnoEntity(
      personalId: 'p1',
      tipoTurnoPreferido: TipoTurno.manana,
      diasSemanaPreferidos: <int>[5, 1, 5],
      observaciones: '   ',
    );
    final Map<String, dynamic> json = PreferenciaTurnoSupabaseModel.fromEntity(e).toJson();

    expect(json['tipo_turno_preferido'], 'manana');
    expect(json['dias_semana_preferidos'], <int>[1, 5]);
    expect(json['observaciones'], isNull);
    expect(json.containsKey('id'), isFalse);
  });
}
