import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/kanban/orden_kanban_board.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_ui_helpers.dart';
import 'package:flutter_test/flutter_test.dart';

OrdenReparacionEntity _orden(
  String id, {
  EstadoOrdenReparacion estado = EstadoOrdenReparacion.abierta,
  PrioridadOrdenReparacion prioridad = PrioridadOrdenReparacion.normal,
  DateTime? entrada,
  DateTime? cierre,
}) {
  final DateTime fecha = entrada ?? DateTime(2026, 11);
  return OrdenReparacionEntity(
    id: id,
    empresaId: 'e1',
    vehiculoId: 'v1',
    estado: estado,
    prioridad: prioridad,
    fechaEntrada: fecha,
    fechaCierre: cierre,
    createdAt: fecha,
  );
}

void main() {
  final DateTime limite = DateTime(2026, 11, 3);

  group('ordenesDeColumna', () {
    test('solo incluye las órdenes del estado de la columna', () {
      final List<OrdenReparacionEntity> ordenes = <OrdenReparacionEntity>[
        _orden('a'),
        _orden('b', estado: EstadoOrdenReparacion.enProceso),
        _orden('c'),
      ];

      final List<OrdenReparacionEntity> abiertas = ordenesDeColumna(ordenes, EstadoOrdenReparacion.abierta, limite);

      expect(abiertas.map((OrdenReparacionEntity o) => o.id), <String>['a', 'c']);
    });

    test('ordena por prioridad (urgente primero) y luego por antigüedad', () {
      final List<OrdenReparacionEntity> ordenes = <OrdenReparacionEntity>[
        _orden('normal-reciente', entrada: DateTime(2026, 11, 20)),
        _orden('urgente', prioridad: PrioridadOrdenReparacion.urgente, entrada: DateTime(2026, 11, 25)),
        _orden('normal-antigua', entrada: DateTime(2026, 11, 2)),
        _orden('baja', prioridad: PrioridadOrdenReparacion.baja, entrada: DateTime(2026, 10)),
      ];

      final List<OrdenReparacionEntity> abiertas = ordenesDeColumna(ordenes, EstadoOrdenReparacion.abierta, limite);

      expect(abiertas.map((OrdenReparacionEntity o) => o.id), <String>[
        'urgente',
        'normal-antigua',
        'normal-reciente',
        'baja',
      ]);
    });

    test('las cerradas se limitan a las recientes', () {
      final List<OrdenReparacionEntity> ordenes = <OrdenReparacionEntity>[
        _orden('vieja', estado: EstadoOrdenReparacion.cerrada, cierre: DateTime(2026, 11)),
        _orden('reciente', estado: EstadoOrdenReparacion.cerrada, cierre: DateTime(2026, 11, 10)),
      ];

      final List<OrdenReparacionEntity> cerradas = ordenesDeColumna(ordenes, EstadoOrdenReparacion.cerrada, limite);

      expect(cerradas.map((OrdenReparacionEntity o) => o.id), <String>['reciente']);
    });
  });

  group('tablero', () {
    test('las anuladas no tienen columna', () {
      expect(kEstadosTablero, isNot(contains(EstadoOrdenReparacion.anulada)));
    });

    test('cada transición permitida desde una columna lleva a otra columna o a anulada', () {
      for (final EstadoOrdenReparacion estado in kEstadosTablero) {
        for (final EstadoOrdenReparacion destino in transicionesPermitidas(estado)) {
          expect(
            kEstadosTablero.contains(destino) || destino == EstadoOrdenReparacion.anulada,
            isTrue,
            reason: '$estado → $destino',
          );
        }
      }
    });
  });
}
