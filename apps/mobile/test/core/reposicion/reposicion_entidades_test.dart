import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

SolicitudReposicionEntity _solicitud(String id, {String? pedidoId, bool pendiente = true}) {
  return SolicitudReposicionEntity(
    id: id,
    vehiculoId: 'v1',
    productoId: 'p-$id',
    cantidad: 1,
    causa: CausaReposicion.falta,
    estado: pendiente ? EstadoSolicitudReposicion.pendiente : EstadoSolicitudReposicion.servida,
    solicitadoPor: 'u1',
    createdAt: DateTime(2026, 12, 11),
    pedidoId: pedidoId,
  );
}

void main() {
  group('GrupoSolicitudesReposicion.agrupar', () {
    test('junta las líneas de un pedido y respeta el orden de llegada', () {
      final List<GrupoSolicitudesReposicion> grupos = GrupoSolicitudesReposicion.agrupar(<SolicitudReposicionEntity>[
        _solicitud('a', pedidoId: 'P1'),
        _solicitud('b'),
        _solicitud('c', pedidoId: 'P1', pendiente: false),
        _solicitud('d'),
      ]);
      expect(
        grupos.map((GrupoSolicitudesReposicion g) => g.solicitudes.map((SolicitudReposicionEntity s) => s.id)),
        <List<String>>[
          <String>['a', 'c'],
          <String>['b'],
          <String>['d'],
        ],
      );
      expect(grupos.first.esPedido, isTrue);
      expect(grupos.first.pendientes, 1);
      expect(grupos[1].esPedido, isFalse);
    });

    test('lista vacía', () {
      expect(GrupoSolicitudesReposicion.agrupar(<SolicitudReposicionEntity>[]), isEmpty);
    });
  });

  group('Umbrales de oxígeno', () {
    test('la botella usa el umbral de la empresa', () {
      const BotellaOxigenoEntity b = BotellaOxigenoEntity(
        stockVehiculoId: 's',
        productoId: 'p',
        productoNombre: 'BOTELLA',
        posicion: 1,
        nivelPct: 35,
        umbralBajoPct: 40,
        umbralMedioPct: 60,
      );
      expect(b.bajo, isTrue);
      expect(b.copiaNivel(45).medio, isTrue);
      expect(b.copiaNivel(65).medio, isFalse);
    });

    test('ParametrosEmpresaEntity valida igual que la RPC', () {
      expect(const ParametrosEmpresaEntity().error, isNull);
      expect(const ParametrosEmpresaEntity(oxigenoUmbralBajoPct: 4).error, isNotNull);
      expect(const ParametrosEmpresaEntity(oxigenoUmbralBajoPct: 50).error, isNotNull, reason: 'medio ≤ bajo');
      expect(const ParametrosEmpresaEntity(oxigenoUmbralBajoPct: 40, oxigenoUmbralMedioPct: 96).error, isNotNull);
      expect(const ParametrosEmpresaEntity(oxigenoUmbralBajoPct: 40, oxigenoUmbralMedioPct: 60).error, isNull);
    });
  });
}

extension on BotellaOxigenoEntity {
  BotellaOxigenoEntity copiaNivel(int nivel) => BotellaOxigenoEntity(
    stockVehiculoId: stockVehiculoId,
    productoId: productoId,
    productoNombre: productoNombre,
    posicion: posicion,
    nivelPct: nivel,
    umbralBajoPct: umbralBajoPct,
    umbralMedioPct: umbralMedioPct,
  );
}
