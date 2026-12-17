import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
// El modelo no se exporta (solo entity, contract y factory): se prueba desde src
// ignore: implementation_imports
import 'package:ambutrack_core_datasource/src/datasources/ubicaciones_direccion/models/ubicacion_direccion_supabase_model.dart';
import 'package:ambutrack_web/core/services/geocoding_service.dart';
import 'package:ambutrack_web/core/widgets/ubicacion/ubicacion_direccion_controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// Buscador falso: devuelve siempre el mismo punto, o falla
class _BuscadorFalso extends GeocodingService {
  _BuscadorFalso({this.falla = false});

  final bool falla;
  int llamadas = 0;

  @override
  Future<GeocodingResult> geocodificar({required String query, String country = 'ES', String? contexto}) async {
    llamadas++;
    if (falla) {
      throw const GeocodingError('sin resultados');
    }
    return const GeocodingResult(latitud: 36.25, longitud: -5.96, nombre: 'VEJER');
  }
}

const UbicacionDireccionEntity _manual = UbicacionDireccionEntity(
  latitud: 36.1,
  longitud: -5.9,
  fuente: FuenteUbicacion.manual,
);

void main() {
  group('UbicacionDireccionController.persistir', () {
    late List<UbicacionDireccionEntity?> guardados;
    Future<void> guardar(UbicacionDireccionEntity? u) async => guardados.add(u);

    setUp(() => guardados = <UbicacionDireccionEntity?>[]);

    test('sin punto: busca la dirección y la guarda como "sin revisar"', () async {
      final _BuscadorFalso b = _BuscadorFalso();
      final UbicacionDireccionController c = UbicacionDireccionController(geocoding: b);

      await c.persistir(guardar: guardar, direccionCambiada: false, consulta: 'C/ REAL 1');

      expect(guardados.single!.fuente, FuenteUbicacion.auto);
      expect(guardados.single!.latitud, 36.25);
    });

    test('con punto y misma dirección: no hace nada', () async {
      final _BuscadorFalso b = _BuscadorFalso();
      final UbicacionDireccionController c = UbicacionDireccionController(geocoding: b);
      await c.cargar(Future<UbicacionDireccionEntity?>.value(_manual));

      await c.persistir(guardar: guardar, direccionCambiada: false, consulta: 'C/ REAL 1');

      expect(guardados, isEmpty);
      expect(b.llamadas, 0);
    });

    test('cambió la dirección sin tocar el mapa: vuelve a buscar', () async {
      final UbicacionDireccionController c = UbicacionDireccionController(geocoding: _BuscadorFalso());
      await c.cargar(Future<UbicacionDireccionEntity?>.value(_manual));

      await c.persistir(guardar: guardar, direccionCambiada: true, consulta: 'C/ NUEVA 2');

      expect(guardados.single!.fuente, FuenteUbicacion.auto);
    });

    test('chincheta colocada a mano: se guarda tal cual, revisada', () async {
      final _BuscadorFalso b = _BuscadorFalso();
      final UbicacionDireccionController c = UbicacionDireccionController(geocoding: b)..colocar(36.3, -6.1);

      await c.persistir(guardar: guardar, direccionCambiada: true, consulta: 'C/ NUEVA 2');

      expect(guardados.single, const UbicacionDireccionEntity(latitud: 36.3, longitud: -6.1, fuente: FuenteUbicacion.manual));
      expect(b.llamadas, 0);
    });

    test('quitar el punto guarda null', () async {
      final UbicacionDireccionController c = UbicacionDireccionController(geocoding: _BuscadorFalso());
      await c.cargar(Future<UbicacionDireccionEntity?>.value(_manual));
      c.quitar();

      await c.persistir(guardar: guardar, direccionCambiada: false, consulta: 'C/ REAL 1');

      expect(guardados, <UbicacionDireccionEntity?>[null]);
    });

    test('si el buscador falla no guarda nada ni lanza error', () async {
      final UbicacionDireccionController c = UbicacionDireccionController(geocoding: _BuscadorFalso(falla: true));

      await c.persistir(guardar: guardar, direccionCambiada: true, consulta: 'POBLADO DE VARELA');

      expect(guardados, isEmpty);
    });

    test('buscar + "dar por buena" queda revisada', () async {
      final UbicacionDireccionController c = UbicacionDireccionController(geocoding: _BuscadorFalso());

      expect(await c.buscar('C/ REAL 1'), isTrue);
      expect(c.valor!.revisada, isFalse);
      c.confirmar();
      expect(c.valor!.revisada, isTrue);
      expect(c.modificado, isTrue);
    });
  });

  group('UbicacionDireccionSupabaseModel', () {
    test('lee el point de Postgres "(lng,lat)"', () {
      final UbicacionDireccionEntity? u = UbicacionDireccionSupabaseModel.desdeCentro(<String, dynamic>{
        'coordenadas_gps': '(-5.9234332,36.1882719)',
        'coordenadas_geo_fuente': 'auto',
      });
      expect(u!.latitud, 36.1882719);
      expect(u.longitud, -5.9234332);
      expect(u.fuente, FuenteUbicacion.auto);
    });

    test('punto antiguo sin fuente se da por revisado', () {
      final UbicacionDireccionEntity? u = UbicacionDireccionSupabaseModel.desdePaciente(<String, dynamic>{
        'domicilio_latitud': 36.2,
        'domicilio_longitud': -5.9,
      });
      expect(u!.revisada, isTrue);
    });

    test('escribe el point como "(lng,lat)" y null al quitar', () {
      expect(
        UbicacionDireccionSupabaseModel.aCentro(_manual)['coordenadas_gps'],
        '(-5.9,36.1)',
      );
      expect(UbicacionDireccionSupabaseModel.aPaciente(null), <String, dynamic>{
        'domicilio_latitud': null,
        'domicilio_longitud': null,
        'domicilio_geo_fuente': null,
      });
    });
  });
}
