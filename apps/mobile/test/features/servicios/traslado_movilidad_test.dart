import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/widgets/card/traslado_card_partes.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/widgets/traslado_movilidad.dart';
import 'package:flutter_test/flutter_test.dart';

TrasladoEntity _t({
  String? modo,
  int acompanantes = 0,
  bool? camilla,
  bool? silla,
  bool? ayuda,
  bool? acompanante,
}) =>
    TrasladoEntity(
      id: 't1',
      modoTraslado: modo,
      numAcompanantes: acompanantes,
      requiereCamilla: camilla,
      requiereSillaRuedas: silla,
      requiereAyuda: ayuda,
      requiereAcompanante: acompanante,
    );

void main() {
  group('ModoTraslado.de', () {
    test('usa modo_traslado cuando viene informado', () {
      expect(ModoTraslado.de(_t(modo: 'camilla_palas', camilla: true)), ModoTraslado.camillaPalas);
      expect(ModoTraslado.de(_t(modo: 'silla_electrica', silla: true)), ModoTraslado.sillaElectrica);
    });

    test('sin modo (datos antiguos) se deduce de los booleanos', () {
      expect(ModoTraslado.de(_t(camilla: true)), ModoTraslado.camilla);
      expect(ModoTraslado.de(_t(silla: true)), ModoTraslado.sillaRuedas);
      expect(ModoTraslado.de(_t()), ModoTraslado.sentado);
    });
  });

  group('Acompañantes', () {
    test('texto según número', () {
      expect(TrasladoMovilidad.textoAcompanantes(_t()), 'Sin acompañante');
      expect(TrasladoMovilidad.textoAcompanantes(_t(acompanantes: 1)), '1 acompañante');
      expect(TrasladoMovilidad.textoAcompanantes(_t(acompanantes: 3)), '3 acompañantes');
    });

    test('marcado sin número cuenta como 1', () {
      expect(TrasladoMovilidad.acompanantes(_t(acompanante: true)), 1);
    });
  });

  group('CardRequisitos.iconos', () {
    test('sentado sin extras no pinta iconos', () {
      expect(CardRequisitos.iconos(_t(modo: 'sentado')), isEmpty);
    });

    test('modo, ayuda y acompañantes con cantidad si hay más de uno', () {
      final List<RequisitoCard> r = CardRequisitos.iconos(_t(modo: 'camilla', ayuda: true, acompanantes: 2));
      expect(r.map((RequisitoCard e) => e.texto), <String>['Camilla', 'Necesita ayuda', '2 acompañantes']);
      expect(r.last.cantidad, 2);
    });
  });
}
