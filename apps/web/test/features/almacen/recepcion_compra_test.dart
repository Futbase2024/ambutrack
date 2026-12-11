import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/recepcion_compra_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

const ProductoEntity _simple = ProductoEntity(id: 'p1', nombre: 'Gasas', unidadMedida: 'ud');
const ProductoEntity _conLote = ProductoEntity(
  id: 'p2',
  nombre: 'Paracetamol',
  unidadMedida: 'ud',
  loteObligatorio: true,
  tieneCaducidad: true,
);
const ProductoEntity _conSerie = ProductoEntity(
  id: 'p3',
  nombre: 'DESA',
  unidadMedida: 'ud',
  numeroSerieObligatorio: true,
);

void main() {
  test('producto sin requisitos: solo cantidad positiva', () {
    expect(validarLineaRecepcion(_simple, const LineaRecepcionCompra(productoId: 'p1', cantidad: 3)), isNull);
    expect(validarLineaRecepcion(_simple, const LineaRecepcionCompra(productoId: 'p1', cantidad: 0)), isNotNull);
  });

  test('lote y caducidad obligatorios', () {
    expect(
      validarLineaRecepcion(_conLote, const LineaRecepcionCompra(productoId: 'p2', cantidad: 1)),
      contains('lote'),
    );
    expect(
      validarLineaRecepcion(_conLote, const LineaRecepcionCompra(productoId: 'p2', cantidad: 1, lote: 'L1')),
      contains('caducidad'),
    );
    expect(
      validarLineaRecepcion(
        _conLote,
        LineaRecepcionCompra(productoId: 'p2', cantidad: 1, lote: 'L1', fechaCaducidad: DateTime(2028)),
      ),
      isNull,
    );
  });

  test('nº de serie: obligatorio y una unidad por línea', () {
    expect(validarLineaRecepcion(_conSerie, const LineaRecepcionCompra(productoId: 'p3', cantidad: 1)), isNotNull);
    expect(
      validarLineaRecepcion(_conSerie, const LineaRecepcionCompra(productoId: 'p3', cantidad: 2, numeroSerie: 'S')),
      isNotNull,
    );
    expect(
      validarLineaRecepcion(_conSerie, const LineaRecepcionCompra(productoId: 'p3', cantidad: 1, numeroSerie: 'S')),
      isNull,
    );
  });

  test('la línea se serializa con la fecha en formato ISO de día', () {
    final LineaRecepcionCompra l = LineaRecepcionCompra(
      productoId: 'p2',
      cantidad: 5,
      lote: 'L1',
      fechaCaducidad: DateTime(2028, 1, 9),
      precioUnitario: 1.5,
    );
    expect(l.toJson()['fecha_caducidad'], '2028-01-09');
    expect(l.toJson()['precio_unitario'], 1.5);
  });
}
