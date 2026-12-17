import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/sugeridor_rutas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

/// Hospital en (36.50, -6.20); domicilios cerca salvo los indicados
const LatLng _hospital = LatLng(36.50, -6.20);

TrasladoEntity _t(String id, {int hora = 10, int minuto = 0, String? conductor, String estado = 'pendiente'}) =>
    TrasladoEntity(
      id: id,
      estado: estado,
      idPersonalConductor: conductor,
      horaProgramada: DateTime(2026, 12, 18, hora, minuto),
    );

void main() {
  /// id → (origen, destino)
  final Map<String, (LatLng, LatLng)> puntos = <String, (LatLng, LatLng)>{
    'A': (const LatLng(36.52, -6.21), _hospital),
    'B': (const LatLng(36.53, -6.22), _hospital),
    'C': (const LatLng(36.54, -6.20), _hospital),
    'LEJOS': (const LatLng(37.40, -5.90), _hospital), // ~100 km
    'OTRO': (const LatLng(36.52, -6.21), const LatLng(36.70, -6.10)), // otro destino
    'V1': (_hospital, const LatLng(36.52, -6.21)), // vueltas desde el hospital
    'V2': (_hospital, const LatLng(36.58, -6.22)), // ~7 km del otro domicilio
  };
  LatLng? punto(TrasladoEntity t, {required bool origen}) {
    final (LatLng, LatLng)? p = puntos[t.id];
    return p == null ? null : (origen ? p.$1 : p.$2);
  }

  const SugeridorRutas sugeridor = SugeridorRutas();

  test('junta idas al mismo hospital con horas cercanas', () {
    final List<SugerenciaRuta> s = sugeridor.sugerir(
      <TrasladoEntity>[_t('A'), _t('B', minuto: 20), _t('C', hora: 12)],
      punto,
    );
    expect(s, hasLength(1));
    expect(s.first.ids, <String>['A', 'B']);
    expect(s.first.comun, ComunRuta.destino);
  });

  test('no junta recogidas lejanas, otros destinos ni asignados o empezados', () {
    final List<SugerenciaRuta> s = sugeridor.sugerir(
      <TrasladoEntity>[
        _t('A'),
        _t('LEJOS'),
        _t('OTRO'),
        _t('B', conductor: 'X'),
        _t('C', estado: 'en_transito'),
      ],
      punto,
    );
    expect(s, isEmpty);
  });

  test('junta vueltas desde el mismo hospital por origen', () {
    final List<SugerenciaRuta> s = sugeridor.sugerir(<TrasladoEntity>[_t('V1'), _t('V2', minuto: 10)], punto);
    expect(s, hasLength(1));
    expect(s.first.comun, ComunRuta.origen);
  });

  test('como mucho 4 por grupo', () {
    puntos.addAll(<String, (LatLng, LatLng)>{
      'D': (const LatLng(36.52, -6.20), _hospital),
      'E': (const LatLng(36.51, -6.21), _hospital),
    });
    final List<SugerenciaRuta> s = sugeridor.sugerir(
      <TrasladoEntity>[_t('A'), _t('B'), _t('C'), _t('D'), _t('E')],
      punto,
    );
    expect(s.first.traslados, hasLength(4));
  });
}
