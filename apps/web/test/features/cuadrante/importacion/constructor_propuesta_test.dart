import 'package:ambutrack_web/features/cuadrante/importacion/domain/constructor_propuesta.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/cuadrante_excel_parser.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/traductor_codigos.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cuadrante_fixture.dart';

void main() {
  final TraductorCodigos traductor = TraductorCodigos(
    plantillasPorCodigo: <String, String>{
      for (final String c in <String>['M', 'T', 'N', '6', '7', '8', '13', '15', '18', '22', '24', 'M/T']) c: 'p-$c',
    },
    ausenciasPorCodigo: <String, String>{'BJ': 'a-baja', 'V': 'a-vac', 'AP': 'a-ap'},
  );

  group('TraductorCodigos', () {
    test('turnos, ausencias, libres y desconocidos', () {
      expect(traductor.traducir('m/t'), const CeldaTurno(plantillaId: 'p-M/T', codigo: 'M/T'));
      expect(traductor.traducir('BJ'), const CeldaAusencia(tipoAusenciaId: 'a-baja', codigo: 'BJ'));
      expect(traductor.traducir(''), const CeldaLibre());
      expect(traductor.traducir('XX'), const CeldaDesconocida('XX'));
    });

    test('APx = asuntos propios y 2026 = vacaciones de ese año', () {
      expect(traductor.traducir('AP3'), const CeldaAusencia(tipoAusenciaId: 'a-ap', codigo: 'AP'));
      expect(
        traductor.traducir('2026'),
        const CeldaAusencia(tipoAusenciaId: 'a-vac', codigo: 'V', anioImputacion: 2026),
      );
    });

    test('asignación manual de un código desconocido', () {
      final TraductorCodigos t = traductor.conAsignacion('xx', const CeldaLibre());
      expect(t.traducir('XX'), const CeldaLibre());
    });
  });

  group('ConstructorPropuesta', () {
    final HojaCuadrante hoja = const CuadranteExcelParser().parse(crearCuadranteEnero2027());
    final Map<int, String> filas = <int, String>{
      for (final FilaCuadrante f in hoja.filas) f.filaExcel: 'id-${f.filaExcel}',
    };
    final PropuestaImportacion propuesta = const ConstructorPropuesta().construir(
      hoja: hoja,
      anio: 2027,
      mes: 1,
      emparejamientos: filas,
      traductor: traductor,
    );

    List<AusenciaPropuesta> ausenciasDe(String id) =>
        propuesta.ausencias.where((AusenciaPropuesta a) => a.personalId == id).toList();

    test('una baja de todo el mes es una sola ausencia de 31 días', () {
      final List<AusenciaPropuesta> mora = ausenciasDe('id-6');
      expect(mora, hasLength(1));
      expect(mora.single.dias, 31);
      expect(mora.single.toRpcJson()['fecha_inicio'], '2027-01-01');
      expect(mora.single.toRpcJson()['fecha_fin'], '2027-01-31');
    });

    test('turnos con su plantilla y fecha', () {
      final List<TurnoPropuesto> marrero = propuesta.turnos
          .where((TurnoPropuesto t) => t.personalId == 'id-7')
          .toList();
      expect(marrero.map((TurnoPropuesto t) => t.codigo), <String>['15', 'T', 'T', '13', '22', 'M', '8']);
      expect(marrero.first.toRpcJson(), <String, dynamic>{
        'id_personal': 'id-7',
        'fecha': '2027-01-02',
        'plantilla_id': 'p-15',
      });
    });

    test('vacaciones seguidas, separadas por año de imputación', () {
      final List<AusenciaPropuesta> miguel = ausenciasDe('id-10');
      final Iterable<String> resumen = miguel.map(
        (AusenciaPropuesta a) => '${a.codigo}:${a.fechaInicio.day}-${a.fechaFin.day}:${a.anioImputacion}',
      );
      expect(resumen, <String>['AP:3-3:null', 'V:22-28:null', 'V:29-29:2026', 'V:30-30:2027', 'V:31-31:null']);
      expect(miguel[2].toRpcJson()['anio_imputacion'], 2026);
      expect(miguel[1].toRpcJson().containsKey('anio_imputacion'), isFalse);
    });

    test('vacaciones y turnos de noche de Toledo', () {
      expect(ausenciasDe('id-9').single.dias, 14);
      final Iterable<String> codigos = propuesta.turnos
          .where((TurnoPropuesto t) => t.personalId == 'id-9')
          .map((TurnoPropuesto t) => t.codigo);
      expect(codigos, <String>['M', 'N', '6', 'N', 'N', 'N']);
    });

    test('recoge los códigos desconocidos', () {
      expect(propuesta.desconocidas, <CeldaPendiente>[
        const CeldaPendiente(filaExcel: 10, nombre: 'MIGUEL ANGEL FERNANDEZ BARRIOS', dia: 4, codigo: 'XX'),
      ]);
    });

    test('las filas sin emparejar se ignoran', () {
      final PropuestaImportacion solo = const ConstructorPropuesta().construir(
        hoja: hoja,
        anio: 2027,
        mes: 1,
        emparejamientos: <int, String>{7: 'id-7'},
        traductor: traductor,
      );
      expect(solo.personalIds, <String>['id-7']);
      expect(solo.ausencias, isEmpty);
    });

    test('febrero ignora las columnas 29-31', () {
      final PropuestaImportacion feb = const ConstructorPropuesta().construir(
        hoja: hoja,
        anio: 2027,
        mes: 2,
        emparejamientos: filas,
        traductor: traductor,
      );
      expect(feb.ausencias.every((AusenciaPropuesta a) => a.fechaFin.month == 2 && a.fechaFin.day <= 28), isTrue);
    });
  });
}
