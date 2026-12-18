import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/home_android/domain/siguiente_accion.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _hoy = DateTime(2026, 12, 18);

DateTime _h(int hora, int min) => DateTime(2026, 12, 18, hora, min);

TrasladoEntity _t(
  String id, {
  String estado = 'recibido_conductor',
  DateTime? programada,
  DateTime? cita,
  int? recoger,
  int? dejar,
  DateTime? estimada,
}) =>
    TrasladoEntity(
      id: id,
      estado: estado,
      fecha: _hoy,
      horaProgramada: programada,
      horaCita: cita,
      rutaOrdenRecogida: recoger,
      rutaOrdenEntrega: dejar,
      rutaHoraEstimada: estimada,
    );

void main() {
  group('SiguienteAccion.de', () {
    test('sin servicios accionables no sugiere nada', () {
      expect(SiguienteAccion.de(<TrasladoEntity>[_t('A', estado: 'finalizado')]), isNull);
    });

    test('pendientes de recoger: la recogida más próxima', () {
      final SugerenciaAccion? s = SiguienteAccion.de(<TrasladoEntity>[
        _t('B', programada: _h(12, 40)),
        _t('A', programada: _h(11, 50)),
      ]);
      expect(s?.traslado.id, 'A');
      expect(s?.motivo, 'Próxima recogida 11:50');
      expect(s?.horaObjetivo, _h(11, 50));
    });

    test('por confirmar: pide confirmar la recepción', () {
      final SugerenciaAccion? s = SiguienteAccion.de(<TrasladoEntity>[
        _t('A', estado: 'asignado', programada: _h(9, 0)),
      ]);
      expect(s?.motivo, 'Confirma la recepción · recogida 09:00');
    });

    test('a bordo va antes que por recoger, y baja primero el de cita más temprana', () {
      final SugerenciaAccion? s = SiguienteAccion.de(<TrasladoEntity>[
        _t('R', programada: _h(10, 0)),
        _t('B', estado: 'en_transito', programada: _h(12, 0), cita: _h(13, 30)),
        _t('A', estado: 'saliendo_origen', programada: _h(12, 10), cita: _h(13, 0)),
      ]);
      expect(s?.traslado.id, 'A');
      expect(s?.motivo, 'Dejar primero: cita 13:00');
    });

    test('a bordo sin cita: baja primero quien se recogió antes', () {
      final SugerenciaAccion? s = SiguienteAccion.de(<TrasladoEntity>[
        _t('B', estado: 'en_transito', programada: _h(13, 40)),
        _t('A', estado: 'en_transito', programada: _h(13, 0)),
      ]);
      expect(s?.traslado.id, 'A');
      expect(s?.horaObjetivo, isNull);
    });

    test('en destino o en origen tienen prioridad sobre los a bordo', () {
      final SugerenciaAccion? s = SiguienteAccion.de(<TrasladoEntity>[
        _t('A', estado: 'en_transito', cita: _h(9, 0)),
        _t('B', estado: 'en_origen'),
        _t('C', estado: 'en_destino'),
      ]);
      expect(s?.traslado.id, 'C');
    });

    test('ruta compartida: manda la siguiente parada aceptada', () {
      final SugerenciaAccion? s = SiguienteAccion.de(<TrasladoEntity>[
        _t('A', estado: 'en_transito', recoger: 1, dejar: 3),
        _t('B', recoger: 2, dejar: 4, estimada: _h(11, 50)),
      ]);
      expect(s?.traslado.id, 'B');
      expect(s?.motivo, 'Parada 2 de 4 de la ruta: recoger');
      expect(s?.horaObjetivo, _h(11, 50));
    });
  });

  group('SugerenciaAccion.urgencia', () {
    final SugerenciaAccion s = SugerenciaAccion(traslado: _t('A'), motivo: 'x', horaObjetivo: _h(12, 0));

    test('con margen, pronto y tarde', () {
      expect(s.urgencia(_h(11, 30)), UrgenciaAccion.holgada);
      expect(s.urgencia(_h(11, 52)), UrgenciaAccion.pronto);
      expect(s.urgencia(_h(12, 5)), UrgenciaAccion.tarde);
      expect(s.minutosRestantes(_h(12, 5)), -5);
    });
  });

  group('SiguienteAccion.ordenar y saltaRuta', () {
    test('pone el sugerido delante sin alterar el resto', () {
      final List<TrasladoEntity> lista = <TrasladoEntity>[_t('A'), _t('B'), _t('C')];
      final SugerenciaAccion s = SugerenciaAccion(traslado: lista[1], motivo: 'x');
      expect(SiguienteAccion.ordenar(lista, s).map((TrasladoEntity t) => t.id), <String>['B', 'A', 'C']);
    });

    test('avisa solo al llegar a una parada de la ruta que no es la sugerida', () {
      final TrasladoEntity a = _t('A', recoger: 1, dejar: 3);
      final TrasladoEntity b = _t('B', recoger: 2, dejar: 4);
      final SugerenciaAccion s = SugerenciaAccion(traslado: a, motivo: 'x');
      expect(SiguienteAccion.saltaRuta(b, EstadoTraslado.enOrigen, s), isTrue);
      expect(SiguienteAccion.saltaRuta(b, EstadoTraslado.recibidoConductor, s), isFalse);
      expect(SiguienteAccion.saltaRuta(a, EstadoTraslado.enOrigen, s), isFalse);
      expect(SiguienteAccion.saltaRuta(_t('C'), EstadoTraslado.enOrigen, s), isFalse);
    });
  });
}
