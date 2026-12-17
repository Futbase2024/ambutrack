import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/caducidad_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/linea_control_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/preparador_control_farmacia.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CaducidadFarmacia', () {
    test('lee M/AA como el último día del mes', () {
      expect(CaducidadFarmacia.leer('12/26'), DateTime(2026, 12, 31));
      expect(CaducidadFarmacia.leer('2/28'), DateTime(2028, 2, 29));
      expect(CaducidadFarmacia.leer('4-2027'), DateTime(2027, 4, 30));
      expect(CaducidadFarmacia.leer('13/26'), isNull);
      expect(CaducidadFarmacia.leer('abc'), isNull);
    });

    test('la lista se ordena y sin repetidas; una fecha mala invalida la lista', () {
      expect(CaducidadFarmacia.leerLista('4/27, 1/27 4/27'), <DateTime>[DateTime(2027, 1, 31), DateTime(2027, 4, 30)]);
      expect(CaducidadFarmacia.leerLista(''), isEmpty);
      expect(CaducidadFarmacia.leerLista('4/27, 99'), isNull);
    });

    test('estado respecto a hoy', () {
      final DateTime hoy = DateTime(2026, 12, 16);
      expect(CaducidadFarmacia.estado(DateTime(2026, 11, 30), hoy: hoy), EstadoCaducidad.caducada);
      expect(CaducidadFarmacia.estado(DateTime(2026, 12, 31), hoy: hoy), EstadoCaducidad.esteMes);
      expect(CaducidadFarmacia.estado(DateTime(2027, 3, 31), hoy: hoy), EstadoCaducidad.proxima);
      expect(CaducidadFarmacia.estado(DateTime(2027, 4, 30), hoy: hoy), EstadoCaducidad.vigente);
      expect(CaducidadFarmacia.formato(DateTime(2026, 12, 31)), '12/26');
    });
  });

  group('PreparadorControlFarmacia', () {
    const PreparadorControlFarmacia preparador = PreparadorControlFarmacia();
    const Map<String, String> catalogo = <String, String>{'ven': 'VENTOLIN AMP', 'adr': 'ADRENALINA'};

    test('desde la lectura: empareja, marca dudosas las fechas ilegibles y deja sin producto lo desconocido', () {
      final List<LineaControlFarmacia> lineas = preparador.desdeLectura(
        const <FilaControlFarmacia>[
          FilaControlFarmacia(
            seccion: 'VIALES',
            nombre: 'ADRENALINA',
            caducidades: <String>['12/26'],
            total: 39,
            productoId: 'adr',
          ),
          FilaControlFarmacia(
            seccion: 'VIALES',
            nombre: 'RARO',
            caducidades: <String>['xx'],
            total: 3,
            productoId: 'nope',
          ),
        ],
        const <String, int>{'adr': 5},
        catalogo,
      );
      expect(lineas[0].estado, EstadoLineaControl.correcta);
      expect(lineas[0].cantidadActual, 5);
      expect(lineas[0].cambia, isTrue);
      expect(lineas[1].estado, EstadoLineaControl.sinProducto);
      expect(lineas[1].cantidadActual, isNull);
      expect(lineas[1].dudosa, isTrue);
    });

    test('al grabar suma las filas del mismo producto y junta sus fechas; omite las incompletas', () {
      final List<LineaRevisionFarmaciaInput> grabar = preparador.aGrabar(<LineaControlFarmacia>[
        LineaControlFarmacia(
          indice: 0,
          seccion: 'VIALES',
          orden: 10,
          nombreHoja: 'VENTOLIN',
          productoId: 'ven',
          cantidad: 29,
          caducidades: <DateTime>[DateTime(2027, 4, 30), DateTime(2028, 12, 31)],
        ),
        LineaControlFarmacia(
          indice: 1,
          seccion: 'VIALES',
          orden: 20,
          nombreHoja: 'VENTOLIN',
          productoId: 'ven',
          cantidad: 2,
          caducidades: <DateTime>[DateTime(2027, 7, 31)],
        ),
        const LineaControlFarmacia(indice: 2, seccion: 'VIALES', orden: 30, nombreHoja: 'SIN', cantidad: 4),
        const LineaControlFarmacia(
          indice: 3,
          seccion: 'VIALES',
          orden: 40,
          nombreHoja: 'ADRENALINA',
          productoId: 'adr',
          cantidad: 39,
          incluir: false,
        ),
      ]);
      expect(grabar, hasLength(1));
      expect(grabar.single.cantidad, 31);
      expect(grabar.single.caducidades.first, DateTime(2027, 4, 30));
      expect(grabar.single.caducidades, hasLength(3));
      expect(grabar.single.orden, 10);
    });
  });
}
