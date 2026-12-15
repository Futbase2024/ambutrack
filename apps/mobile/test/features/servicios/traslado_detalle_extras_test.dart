import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/cubit/traslado_detalle_extras_cubit.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/widgets/detalle/detalle_ruta_punto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

CentroHospitalarioEntity _centro({String? gps}) => CentroHospitalarioEntity(
      id: 'c1',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      nombre: 'H. PTO. REAL',
      direccion: 'N-IV KM 665',
      localidadNombre: 'PUERTO REAL',
      coordenadasGps: gps,
      activo: true,
    );

PacienteEntity _paciente({double? lat, double? lng, String? info}) => PacienteEntity(
      id: 'p1',
      nombre: 'JUAN',
      primerApellido: 'GOMEZ',
      tipoDocumento: 'DNI',
      documento: '',
      sexo: 'HOMBRE',
      fechaNacimiento: DateTime(2000),
      recogidaPiso: '2',
      recogidaPuerta: 'B',
      recogidaInformacionAdicional: info,
      domicilioLatitud: lat,
      domicilioLongitud: lng,
    );

void main() {
  group('TrasladoDetalleExtrasCubit.buscarCentro', () {
    final List<CentroHospitalarioEntity> centros = <CentroHospitalarioEntity>[_centro()];

    test('encuentra por nombre sin importar mayúsculas ni espacios', () {
      expect(TrasladoDetalleExtrasCubit.buscarCentro(centros, '  h. pto. real '), isNotNull);
    });

    test('encuentra por ID (datos antiguos)', () {
      expect(TrasladoDetalleExtrasCubit.buscarCentro(centros, 'c1')?.nombre, 'H. PTO. REAL');
    });

    test('null si no existe o viene vacío', () {
      expect(TrasladoDetalleExtrasCubit.buscarCentro(centros, 'OTRO'), isNull);
      expect(TrasladoDetalleExtrasCubit.buscarCentro(centros, ''), isNull);
    });
  });

  group('PuntoRuta.desde', () {
    test('centro: navega a la dirección real, no al nombre corto', () {
      final PuntoRuta p = PuntoRuta.desde(
        etiqueta: 'DESTINO',
        color: Colors.red,
        tipo: 'centro_hospitalario',
        valor: 'H. PTO. REAL',
        ubicacionCentro: 'Planta 3',
        centro: _centro(),
      );
      expect(p.navegarA, 'N-IV KM 665, PUERTO REAL');
      expect(p.tipo, 'Centro hospitalario');
      expect(p.detalles, <String>['N-IV KM 665, PUERTO REAL', 'Ubicación: Planta 3']);
    });

    test('centro con coordenadas: navega a lat,lng', () {
      final PuntoRuta p = PuntoRuta.desde(
        etiqueta: 'DESTINO',
        color: Colors.red,
        tipo: 'centro_hospitalario',
        valor: 'H. PTO. REAL',
        centro: _centro(gps: '36.52, -6.19'),
      );
      expect(p.navegarA, '36.52,-6.19');
    });

    test('centro con point de Postgres "(lng,lat)": se invierte a lat,lng', () {
      final PuntoRuta p = PuntoRuta.desde(
        etiqueta: 'DESTINO',
        color: Colors.red,
        tipo: 'centro_hospitalario',
        valor: 'H. PTO. REAL',
        centro: _centro(gps: '(-6.15,36.52)'),
      );
      expect(p.navegarA, '36.52,-6.15');
    });

    test('centro aún sin resolver: usa el nombre guardado', () {
      final PuntoRuta p = PuntoRuta.desde(
        etiqueta: 'DESTINO',
        color: Colors.red,
        tipo: 'centro_hospitalario',
        valor: 'H. PTO. REAL',
      );
      expect(p.navegarA, 'H. PTO. REAL');
    });

    test('domicilio del paciente: piso/puerta y sin repetir indicaciones iguales a la dirección', () {
      final PuntoRuta p = PuntoRuta.desde(
        etiqueta: 'ORIGEN',
        color: Colors.green,
        tipo: 'domicilio_paciente',
        valor: 'CALLE JARILLO, 25',
        paciente: _paciente(info: 'calle jarillo, 25'),
      );
      expect(p.detalles, <String>['Piso 2 · Puerta B']);
      expect(p.navegarA, 'CALLE JARILLO, 25');
    });

    test('domicilio con coordenadas del paciente: navega a lat,lng', () {
      final PuntoRuta p = PuntoRuta.desde(
        etiqueta: 'ORIGEN',
        color: Colors.green,
        tipo: 'domicilio_paciente',
        valor: 'CALLE JARILLO, 25',
        paciente: _paciente(lat: 36.5, lng: -6.1, info: 'Timbre roto'),
      );
      expect(p.navegarA, '36.5,-6.1');
      expect(p.detalles, contains('Indicaciones: Timbre roto'));
    });
  });

  test('TrasladoEntity.requiereEquipamientoEspecial usa los requisitos reales', () {
    expect(const TrasladoEntity(id: 't').requiereEquipamientoEspecial, isFalse);
    expect(const TrasladoEntity(id: 't', requiereCamilla: true).requiereEquipamientoEspecial, isTrue);
  });
}
