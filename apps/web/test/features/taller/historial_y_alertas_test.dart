import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_entrada.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alertas_columns.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/historial/historial_columns.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _fecha = DateTime(2026, 11, 10);

OrdenReparacionEntity _orden(String id, EstadoOrdenReparacion estado, {String? mantenimientoId}) =>
    OrdenReparacionEntity(
      id: id,
      empresaId: 'e1',
      vehiculoId: 'v1',
      estado: estado,
      mantenimientoId: mantenimientoId,
      fechaEntrada: _fecha,
      fechaFinalizacion: _fecha.add(const Duration(days: 3)),
      costoTotal: 100,
      createdAt: _fecha,
    );

MantenimientoEntity _mant(String id, EstadoMantenimiento estado) => MantenimientoEntity(
  id: id,
  vehiculoId: 'v1',
  fecha: _fecha,
  kmVehiculo: 1000,
  tipoMantenimiento: TipoMantenimiento.basico,
  descripcion: 'Cambio de aceite',
  costoTotal: 50,
  estado: estado,
  empresaId: 'e1',
  createdAt: _fecha,
);

ItvRevisionEntity _itv(String id, EstadoItvRevision estado) => ItvRevisionEntity(
  id: id,
  createdAt: _fecha,
  updatedAt: _fecha,
  vehiculoId: 'v1',
  fecha: _fecha,
  tipo: TipoItvRevision.itv,
  resultado: ResultadoItvRevision.favorable,
  kmVehiculo: 1000,
  costoTotal: 40,
  estado: estado,
);

AlertaMantenimientoEntity _alerta(
  String id, {
  EstadoAlertaMantenimiento estado = EstadoAlertaMantenimiento.activa,
  SeveridadAlertaMantenimiento severidad = SeveridadAlertaMantenimiento.info,
  int dias = 10,
}) => AlertaMantenimientoEntity(
  id: id,
  tipo: TipoAlertaMantenimiento.itv,
  severidad: severidad,
  estado: estado,
  detalle: 'ITV próxima a vencer',
  dias: dias,
  esPlazo: true,
  primeraDeteccion: _fecha,
);

void main() {
  group('construirHistorial', () {
    final List<HistorialEntrada> historial = construirHistorial(
      ordenes: <OrdenReparacionEntity>[
        _orden('o-abierta', EstadoOrdenReparacion.abierta),
        _orden('o-cerrada', EstadoOrdenReparacion.cerrada, mantenimientoId: 'm-con-orden'),
        _orden('o-anulada', EstadoOrdenReparacion.anulada),
      ],
      mantenimientos: <MantenimientoEntity>[
        _mant('m-programado', EstadoMantenimiento.programado),
        _mant('m-completado', EstadoMantenimiento.completado),
        _mant('m-con-orden', EstadoMantenimiento.completado),
      ],
      itv: <ItvRevisionEntity>[
        _itv('i-pendiente', EstadoItvRevision.pendiente),
        _itv('i-realizada', EstadoItvRevision.realizada),
      ],
      matriculas: <String, String>{'v1': '1234ABC'},
    );
    final Set<String> ids = historial.map((HistorialEntrada e) => e.id).toSet();

    test('incluye solo lo terminado o anulado de cada fuente', () {
      expect(ids, <String>{'orden_o-cerrada', 'orden_o-anulada', 'mant_m-completado', 'itv_i-realizada'});
    });

    test('no duplica el mantenimiento que ya tiene orden de reparación', () {
      expect(ids, isNot(contains('mant_m-con-orden')));
    });

    test('rellena matrícula, tipo, situación y días', () {
      final HistorialEntrada mant = historial.firstWhere((HistorialEntrada e) => e.id == 'mant_m-completado');
      final HistorialEntrada orden = historial.firstWhere((HistorialEntrada e) => e.id == 'orden_o-cerrada');
      final HistorialEntrada anulada = historial.firstWhere((HistorialEntrada e) => e.id == 'orden_o-anulada');
      expect(mant.vehiculoMatricula, '1234ABC');
      expect(mant.tipo, HistorialTipo.mantenimiento);
      expect(orden.dias, 3);
      expect(anulada.situacion, HistorialSituacion.anulada);
    });

    test('el filtro por defecto oculta las anuladas y filtra por tipo', () {
      expect(historial.where(const HistorialFiltro().matches).length, 3);
      final HistorialFiltro soloItv = const HistorialFiltro().copyWith(tipo: HistorialTipo.itv.name);
      expect(historial.where(soloItv.matches).map((HistorialEntrada e) => e.id), <String>['itv_i-realizada']);
    });
  });

  group('alertas de mantenimiento', () {
    test('ordena pendientes primero y, dentro, por severidad y urgencia', () {
      final List<AlertaMantenimientoEntity> orden = ordenarAlertas(<AlertaMantenimientoEntity>[
        _alerta(
          'vista-critica',
          estado: EstadoAlertaMantenimiento.vista,
          severidad: SeveridadAlertaMantenimiento.critica,
        ),
        _alerta('pend-info'),
        _alerta('pend-critica-lejos', severidad: SeveridadAlertaMantenimiento.critica, dias: -1),
        _alerta('pend-critica-cerca', severidad: SeveridadAlertaMantenimiento.critica, dias: -9),
      ]);
      expect(orden.map((AlertaMantenimientoEntity a) => a.id), <String>[
        'pend-critica-cerca',
        'pend-critica-lejos',
        'pend-info',
        'vista-critica',
      ]);
    });

    test('el filtro por defecto muestra las no resueltas; "todas" incluye el histórico', () {
      final List<AlertaMantenimientoEntity> alertas = <AlertaMantenimientoEntity>[
        _alerta('a'),
        _alerta('p', estado: EstadoAlertaMantenimiento.pospuesta),
        _alerta('r', estado: EstadoAlertaMantenimiento.resuelta),
      ];
      expect(alertas.where(const AlertasFiltro().matches).length, 2);
      expect(alertas.where(const AlertasFiltro(estado: alertaFiltroTodas).matches).length, 3);
      expect(alertas.where(const AlertasFiltro(estado: 'resuelta').matches).single.id, 'r');
    });

    test('textos de días según plazo o espera', () {
      expect(_alerta('x', dias: -3).diasTexto, 'Vencida hace 3 d');
      expect(_alerta('x', dias: 0).diasTexto, 'Vence hoy');
      expect(_alerta('x', dias: 12).diasTexto, 'En 12 d');
    });
  });
}
