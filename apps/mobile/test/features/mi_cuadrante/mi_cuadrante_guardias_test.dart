import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/mi_cuadrante/presentation/cubit/mi_cuadrante_guardias.dart';
import 'package:flutter_test/flutter_test.dart';

ExcepcionFestivoEntity _excepcion(DateTime fecha, String nombre, {bool anual = false, String tipo = 'FESTIVO'}) =>
    ExcepcionFestivoEntity(
      id: nombre,
      nombre: nombre,
      fecha: fecha,
      tipo: tipo,
      repetirAnualmente: anual,
      activo: true,
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
    );

void main() {
  final List<FestivoCalendario> festivos = festivosDe(<ExcepcionFestivoEntity>[
    _excepcion(DateTime(2026, 1, 6), 'Reyes'),
    _excepcion(DateTime(2025, 12, 25), 'Navidad', anual: true),
    _excepcion(DateTime(2026, 7, 2), 'Cierre', tipo: 'EXCEPCION'),
  ]);

  test('solo cuentan las excepciones de tipo FESTIVO', () {
    expect(festivos.map((FestivoCalendario f) => f.nombre), <String>['Reyes', 'Navidad']);
  });

  test('los festivos anuales se repiten cada año', () {
    expect(nombreFestivo(festivos, DateTime(2026, 12, 25)), 'Navidad');
    expect(nombreFestivo(festivos, DateTime(2027, 1, 6)), isNull);
  });

  test('sábados, domingos y festivos son días de guardia', () {
    expect(diaDeGuardia(DateTime(2026, 1, 5), festivos), isFalse); // lunes
    expect(diaDeGuardia(DateTime(2026, 1, 6), festivos), isTrue); // martes, Reyes
    expect(diaDeGuardia(DateTime(2026, 1, 10), festivos), isTrue); // sábado
    expect(diaDeGuardia(DateTime(2026, 1, 11), festivos), isTrue); // domingo
    expect(diaDeGuardia(DateTime(2026, 7, 2), festivos), isFalse); // jueves con excepción no festiva
  });

  test('un festivo nacional en domingo se disfruta el lunes; el local no se mueve', () {
    ExcepcionFestivoEntity santos(String ambito) => ExcepcionFestivoEntity(
      id: ambito,
      nombre: 'TODOS LOS SANTOS',
      fecha: DateTime(2025, 11, 1),
      tipo: 'FESTIVO',
      repetirAnualmente: true,
      ambito: ambito,
      activo: true,
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
    );
    final List<FestivoCalendario> nacional = festivosDe(<ExcepcionFestivoEntity>[santos('NACIONAL')]);
    final List<FestivoCalendario> local = festivosDe(<ExcepcionFestivoEntity>[santos('LOCAL')]);
    expect(nombreFestivo(nacional, DateTime(2026, 11, 1)), isNull); // domingo
    expect(nombreFestivo(nacional, DateTime(2026, 11, 2)), 'TODOS LOS SANTOS'); // lunes
    expect(diaDeGuardia(DateTime(2026, 11, 2), nacional), isTrue);
    expect(nombreFestivo(local, DateTime(2026, 11, 1)), 'TODOS LOS SANTOS');
    expect(diaDeGuardia(DateTime(2026, 11, 2), local), isFalse);
  });
}
