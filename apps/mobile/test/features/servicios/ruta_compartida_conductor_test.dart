import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/servicios/domain/ruta_compartida_conductor.dart';
import 'package:flutter_test/flutter_test.dart';

TrasladoEntity _t(String id, {int? recoger, int? dejar, String estado = 'asignado', DateTime? estimada, DateTime? cita}) =>
    TrasladoEntity(
      id: id,
      estado: estado,
      rutaOrdenRecogida: recoger,
      rutaOrdenEntrega: dejar,
      rutaHoraEstimada: estimada,
      horaCita: cita,
    );

String _paradas(RutaCompartidaConductor r) =>
    r.paradas.map((ParadaRutaConductor p) => '${p.esRecogida ? '+' : '-'}${p.traslado.id}').join(' ');

void main() {
  group('RutaCompartidaConductor', () {
    test('ordena las paradas por la posición guardada por coordinación', () {
      final RutaCompartidaConductor r = RutaCompartidaConductor.de(<TrasladoEntity>[
        _t('B', recoger: 2, dejar: 4),
        _t('A', recoger: 1, dejar: 3),
      ]);

      expect(_paradas(r), '+A +B -A -B');
      expect(r.traslados.map((TrasladoEntity t) => t.id), <String>['A', 'B']);
    });

    test('ignora los traslados sin ruta y los ya terminados', () {
      final RutaCompartidaConductor r = RutaCompartidaConductor.de(<TrasladoEntity>[
        _t('A', recoger: 1, dejar: 3),
        _t('B', recoger: 2, dejar: 4, estado: 'finalizado'),
        _t('C'),
      ]);

      expect(_paradas(r), '+A -A');
    });

    test('sin traslados en ruta está vacía y no hay siguiente parada', () {
      final RutaCompartidaConductor r = RutaCompartidaConductor.de(<TrasladoEntity>[_t('C')]);

      expect(r.vacia, isTrue);
      expect(r.siguiente, isNull);
    });

    test('la siguiente parada es la primera recogida mientras no se recoge', () {
      final RutaCompartidaConductor r = RutaCompartidaConductor.de(<TrasladoEntity>[
        _t('A', recoger: 1, dejar: 3, estado: 'en_origen'),
        _t('B', recoger: 2, dejar: 4),
      ]);

      expect(r.siguiente!.traslado.id, 'A');
      expect(r.siguiente!.esRecogida, isTrue);
      expect(r.numeroDe(r.siguiente!), 1);
    });

    test('con A a bordo, la siguiente es recoger a B', () {
      final RutaCompartidaConductor r = RutaCompartidaConductor.de(<TrasladoEntity>[
        _t('A', recoger: 1, dejar: 3, estado: 'en_transito'),
        _t('B', recoger: 2, dejar: 4),
      ]);

      expect(r.siguiente!.traslado.id, 'B');
      expect(r.siguiente!.esRecogida, isTrue);
    });

    test('con los dos a bordo, la siguiente es dejar a A', () {
      final RutaCompartidaConductor r = RutaCompartidaConductor.de(<TrasladoEntity>[
        _t('A', recoger: 1, dejar: 3, estado: 'en_transito', cita: DateTime(2026, 12, 18, 11, 30)),
        _t('B', recoger: 2, dejar: 4, estado: 'saliendo_origen'),
      ]);

      final ParadaRutaConductor p = r.siguiente!;
      expect(p.traslado.id, 'A');
      expect(p.esRecogida, isFalse);
      expect(p.hora, DateTime(2026, 12, 18, 11, 30));
      expect(r.numeroDe(p), 3);
    });

    test('al terminar A, solo queda dejar a B', () {
      final RutaCompartidaConductor r = RutaCompartidaConductor.de(<TrasladoEntity>[
        _t('A', recoger: 1, dejar: 3, estado: 'finalizado'),
        _t('B', recoger: 2, dejar: 4, estado: 'en_destino'),
      ]);

      expect(_paradas(r), '+B -B');
      expect(r.siguiente!.traslado.id, 'B');
      expect(r.siguiente!.esRecogida, isFalse);
    });

    test('la recogida usa la hora estimada de la ruta', () {
      final DateTime estimada = DateTime(2026, 12, 18, 10, 50);
      final RutaCompartidaConductor r =
          RutaCompartidaConductor.de(<TrasladoEntity>[_t('A', recoger: 1, dejar: 2, estimada: estimada)]);

      expect(r.siguiente!.hora, estimada);
    });
  });
}
