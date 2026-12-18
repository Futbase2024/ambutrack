import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/core/services/osrm_trazado_service.dart';
import 'package:ambutrack_mobile/features/servicios/domain/ruta_compartida_conductor.dart';
import 'package:ambutrack_mobile/features/servicios/domain/ruta_mapa_puntos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

final DateTime _f = DateTime(2026, 12, 18);

CentroHospitalarioEntity _centro(String nombre, String? gps) => CentroHospitalarioEntity(
      id: 'c-$nombre',
      createdAt: _f,
      updatedAt: _f,
      nombre: nombre,
      activo: true,
      coordenadasGps: gps,
    );

TrasladoEntity _t(String id, {String tipoOrigen = 'domicilio_paciente', String? origen}) => TrasladoEntity(
      id: id,
      estado: 'asignado',
      idPaciente: 'p-$id',
      tipoOrigen: tipoOrigen,
      origen: origen,
      tipoDestino: 'centro_hospitalario',
      destino: 'h. la janda ',
      rutaOrdenRecogida: 1,
      rutaOrdenEntrega: 2,
    );

void main() {
  group('RutaMapaPuntos', () {
    test('lee el point de Postgres "(lng,lat)"', () {
      expect(RutaMapaPuntos.leerPunto('(-5.96, 36.25)'), const LatLng(36.25, -5.96));
      expect(RutaMapaPuntos.leerPunto('basura'), isNull);
      expect(RutaMapaPuntos.leerPunto(null), isNull);
    });

    test('ubica domicilio del paciente y centro por nombre; otro domicilio queda sin punto', () {
      final RutaCompartidaConductor ruta = RutaCompartidaConductor.de(<TrasladoEntity>[
        _t('A'),
        _t('B', tipoOrigen: 'otro_domicilio', origen: 'CALLE X'),
      ]);
      final Map<String, LatLng> puntos = RutaMapaPuntos.resolver(
        paradas: ruta.paradas,
        pacientes: <String, UbicacionDireccionEntity>{
          'p-A': const UbicacionDireccionEntity(latitud: 36.1, longitud: -5.9, fuente: FuenteUbicacion.manual),
        },
        centros: <CentroHospitalarioEntity>[_centro('H. LA JANDA', '(-5.96,36.25)')],
      );

      expect(puntos['A|R'], const LatLng(36.1, -5.9));
      expect(puntos['A|D'], const LatLng(36.25, -5.96));
      expect(puntos['B|D'], const LatLng(36.25, -5.96));
      expect(puntos.containsKey('B|R'), isFalse);
    });
  });

  group('OsrmTrazadoService.leerGeometria', () {
    test('convierte [lng, lat] en LatLng', () {
      final List<LatLng>? r = OsrmTrazadoService.leerGeometria(<String, dynamic>{
        'code': 'Ok',
        'routes': <dynamic>[
          <String, dynamic>{
            'geometry': <String, dynamic>{
              'coordinates': <dynamic>[
                <dynamic>[-5.9, 36.1],
                <dynamic>[-5.96, 36.25],
              ],
            },
          },
        ],
      });
      expect(r, const <LatLng>[LatLng(36.1, -5.9), LatLng(36.25, -5.96)]);
    });

    test('respuesta sin ruta → null', () {
      expect(OsrmTrazadoService.leerGeometria(<String, dynamic>{'code': 'NoRoute'}), isNull);
    });
  });
}
