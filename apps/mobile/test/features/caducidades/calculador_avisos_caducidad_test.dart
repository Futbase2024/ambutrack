import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/alertas_turno/domain/models/aviso_caducidad.dart';
import 'package:ambutrack_mobile/features/alertas_turno/domain/services/calculador_avisos_caducidad.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _hoy = DateTime(2026, 12, 3, 10);

StockVehiculoEntity _stock(
  String nombre, {
  DateTime? caducidad,
  String? estado,
  int cantidad = 1,
  bool excluido = false,
  String? lote,
}) => StockVehiculoEntity(
  id: nombre,
  vehiculoId: 'v1',
  productoId: nombre,
  cantidadActual: cantidad,
  productoNombre: nombre,
  fechaCaducidad: caducidad,
  estadoCaducidad: estado,
  excluido: excluido,
  lote: lote,
  updatedAt: _hoy,
);

VehiculoEntity _vehiculo({required DateTime itv, required DateTime seguro, required DateTime homologacion}) =>
    VehiculoEntity(
      id: 'v1',
      createdAt: _hoy,
      updatedAt: _hoy,
      matricula: '1234ABC',
      tipoVehiculo: 'SVB',
      categoria: 'A',
      marca: 'M',
      modelo: 'X',
      anioFabricacion: 2020,
      numeroBastidor: 'B',
      estado: VehiculoEstado.values.first,
      empresaId: 'e1',
      proximaItv: itv,
      fechaVencimientoSeguro: seguro,
      homologacionSanitaria: 'H',
      fechaVencimientoHomologacion: homologacion,
    );

void main() {
  group('material', () {
    test('usa el estado de la vista y, si no viene, la fecha (aviso a 30 días)', () {
      final List<AvisoCaducidad> avisos = CalculadorAvisosCaducidad.deMaterial(<StockVehiculoEntity>[
        _stock('Gasas', estado: 'caducado'),
        _stock('Suero', estado: 'critico'),
        _stock('Vendas', estado: 'ok', caducidad: DateTime(2026, 12, 1)),
        _stock('Guantes', caducidad: DateTime(2026, 12, 20)),
        _stock('Mascarillas', caducidad: DateTime(2027, 6, 1)),
      ], _hoy);

      expect(avisos.map((AvisoCaducidad a) => a.titulo), <String>['Gasas', 'Suero', 'Guantes']);
      expect(avisos.first.caducado, isTrue);
      expect(avisos[1].nivel, NivelCaducidad.proximo);
    });

    test('ignora lo excluido y lo que no tiene existencias; detalle con cantidad y lote', () {
      final List<AvisoCaducidad> avisos = CalculadorAvisosCaducidad.deMaterial(<StockVehiculoEntity>[
        _stock('Excluido', estado: 'caducado', excluido: true),
        _stock('Agotado', estado: 'caducado', cantidad: 0),
        _stock('Adrenalina', estado: 'caducado', cantidad: 3, lote: 'L7'),
      ], _hoy);

      expect(avisos.single.titulo, 'Adrenalina');
      expect(avisos.single.detalle, 'x3 · Lote L7');
    });
  });

  test('vehículo: caducado, a 15 días y lejano', () {
    final List<AvisoCaducidad> avisos = CalculadorAvisosCaducidad.deVehiculo(
      _vehiculo(itv: DateTime(2026, 12, 2), seguro: DateTime(2026, 12, 18), homologacion: DateTime(2027, 3, 1)),
      _hoy,
    );

    expect(avisos.map((AvisoCaducidad a) => a.titulo), <String>['ITV de 1234ABC', 'Seguro de 1234ABC']);
    expect(avisos.first.caducado, isTrue);
    expect(avisos.last.caducado, isFalse);
  });

  test('la lista completa pone primero lo caducado y luego por fecha', () {
    final List<AvisoCaducidad> avisos = CalculadorAvisosCaducidad.calcular(
      ahora: _hoy,
      documentos: <DocumentoPersonalEntity>[
        DocumentoPersonalEntity(id: 'd1', personalId: 'p1', nombre: 'Carnet', fechaCaducidad: DateTime(2026, 12, 10)),
      ],
      material: <StockVehiculoEntity>[
        _stock('Suero', caducidad: DateTime(2026, 12, 5)),
        _stock('Gasas', caducidad: DateTime(2026, 11, 30)),
      ],
    );

    expect(avisos.map((AvisoCaducidad a) => a.titulo), <String>['Gasas', 'Suero', 'Carnet']);
  });
}
