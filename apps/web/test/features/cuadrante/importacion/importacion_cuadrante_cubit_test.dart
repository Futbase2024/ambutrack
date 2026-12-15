import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/emparejador_personal.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/repositories/importacion_cuadrante_repository.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cuadrante_fixture.dart';

class _RepositorioFalso implements ImportacionCuadranteRepository {
  SolicitudImportacionCuadrante? enviada;
  List<ImagenCuadrante>? imagenesLeidas;
  Exception? errorLectura;
  List<DateTime>? consultaVehiculos;

  @override
  Future<DatosImportacionCuadrante> getDatosReferencia() async => const DatosImportacionCuadrante(
    codigosTurno: <CodigoCuadranteEntity>[
      CodigoCuadranteEntity(codigo: 'M', id: 'p-M', nombre: 'Mañana'),
      CodigoCuadranteEntity(codigo: 'T', id: 'p-T', nombre: 'Tarde'),
      CodigoCuadranteEntity(codigo: 'N', id: 'p-N', nombre: 'Noche'),
      CodigoCuadranteEntity(codigo: '6', id: 'p-6', nombre: 'Noche 23 (día anterior) a 6'),
      CodigoCuadranteEntity(codigo: '8', id: 'p-8', nombre: '8 a 15'),
      CodigoCuadranteEntity(codigo: '13', id: 'p-13', nombre: '13 a 22'),
      CodigoCuadranteEntity(codigo: '15', id: 'p-15', nombre: '7 a 22'),
      CodigoCuadranteEntity(codigo: '22', id: 'p-22', nombre: '15 a 22'),
      CodigoCuadranteEntity(codigo: 'M/T', id: 'p-MT', nombre: 'Mañana y tarde'),
    ],
    codigosAusencia: <CodigoCuadranteEntity>[
      CodigoCuadranteEntity(codigo: 'BJ', id: 'a-bj', nombre: 'Baja Médica'),
      CodigoCuadranteEntity(codigo: 'V', id: 'a-v', nombre: 'Vacaciones'),
      CodigoCuadranteEntity(codigo: 'AP', id: 'a-ap', nombre: 'Asuntos Propios'),
    ],
    alias: <String, String>{},
    personal: <PersonaImportableEntity>[
      PersonaImportableEntity(id: 'p1', nombreCompleto: 'José María Mora López'),
      PersonaImportableEntity(id: 'p2', nombreCompleto: 'José Antonio Marrero Sánchez'),
      PersonaImportableEntity(id: 'p3', nombreCompleto: 'Juan Antonio Toledo Lora'),
      PersonaImportableEntity(id: 'p4', nombreCompleto: 'Miguel Ángel Fernández Barrios'),
      PersonaImportableEntity(id: 'p5', nombreCompleto: 'Manuel Núñez Feria', activo: false),
    ],
    vehiculos: <VehiculoImportableEntity>[
      VehiculoImportableEntity(id: 'v1', matricula: '1111AAA', estado: 'activo'),
      VehiculoImportableEntity(id: 'v2', matricula: '2222BBB', estado: 'activo'),
      VehiculoImportableEntity(id: 'v9', matricula: '9999ZZZ', estado: 'baja'),
    ],
  );

  @override
  Future<LecturaImagenCuadranteEntity> leerImagenes(List<ImagenCuadrante> imagenes) async {
    imagenesLeidas = imagenes;
    final Exception? error = errorLectura;
    if (error != null) {
      throw error;
    }
    return const LecturaImagenCuadranteEntity(
      anio: 2027,
      mes: 1,
      numeroDias: 31,
      filas: <FilaLeidaImagenEntity>[
        FilaLeidaImagenEntity(numero: 1, nombre: 'MORA', codigos: <String>['N', '6', 'n'], diasDudosos: <int>{2}),
        FilaLeidaImagenEntity(numero: 2, nombre: 'J.ANTONIO MARRERO', codigos: <String>['', 'M', 'T']),
        FilaLeidaImagenEntity(numero: 3, nombre: 'SIN TURNOS', codigos: <String>['', '']),
      ],
      avisos: <String>['La esquina inferior está cortada'],
    );
  }

  @override
  Future<List<TurnoVehiculoEntity>> getTurnosConVehiculo({
    required List<String> personalIds,
    required DateTime desde,
    required DateTime hasta,
  }) async {
    consultaVehiculos = <DateTime>[desde, hasta];
    return <TurnoVehiculoEntity>[
      TurnoVehiculoEntity(idPersonal: 'p2', idVehiculo: 'v1', fechaInicio: DateTime(2026, 12)),
      TurnoVehiculoEntity(idPersonal: 'p2', idVehiculo: 'v1', fechaInicio: DateTime(2026, 12, 2)),
      TurnoVehiculoEntity(idPersonal: 'p2', idVehiculo: 'v2', fechaInicio: DateTime(2026, 12, 3)),
      // Su vehículo habitual está de baja: no se propone
      TurnoVehiculoEntity(idPersonal: 'p3', idVehiculo: 'v9', fechaInicio: DateTime(2026, 12)),
    ];
  }

  @override
  Future<Map<String, int>> contarTurnosMes({
    required int anio,
    required int mes,
    required List<String> personalIds,
  }) async => <String, int>{'p3': 12};

  @override
  Future<ResultadoImportacionCuadrante> importar(SolicitudImportacionCuadrante solicitud) async {
    enviada = solicitud;
    return ResultadoImportacionCuadrante(
      id: 'imp-1',
      turnos: solicitud.turnos.length,
      ausencias: solicitud.ausencias.length,
      turnosSustituidos: 12,
    );
  }

  @override
  Future<List<ImportacionCuadranteEntity>> getHistorial() async => const <ImportacionCuadranteEntity>[];

  @override
  Future<void> deshacer(String importacionId) async {}

  @override
  Future<void> eliminar(String importacionId) async {}
}

void main() {
  late _RepositorioFalso repo;
  late ImportacionCuadranteCubit cubit;

  setUp(() async {
    repo = _RepositorioFalso();
    cubit = ImportacionCuadranteCubit(repo, hoy: DateTime(2026, 12, 14));
    await cubit.iniciar();
  });

  tearDown(() => cubit.close());

  test('por defecto propone el mes siguiente', () {
    expect(cubit.state.anio, 2027);
    expect(cubit.state.mes, 1);
    expect(cubit.state.operacion, OperacionImportacion.ninguna);
  });

  test('al elegir el archivo lee la hoja y empareja a las cuatro personas', () {
    cubit.seleccionarArchivo('enero.xlsx', crearCuadranteEnero2027());
    final ImportacionCuadranteState s = cubit.state;
    expect(s.hojaSeleccionada, 'CUADRANTE');
    expect(s.hojas, containsAll(<String>['CUADRANTE', 'GUARDIAS']));
    expect(s.seleccion, <int, String>{6: 'p1', 7: 'p2', 9: 'p3', 10: 'p4'});
    expect(s.sugerencias[7]!.metodo, MetodoEmparejamiento.aproximado);
    expect(s.puedeAvanzar, isTrue);
  });

  test('un archivo que no es Excel deja un error y no avanza', () {
    cubit.seleccionarArchivo('foto.png', <int>[1, 2, 3, 4, 5]);
    expect(cubit.state.error, contains('Excel'));
    expect(cubit.state.puedeAvanzar, isFalse);
  });

  test('la misma persona en dos filas impide avanzar', () {
    cubit
      ..seleccionarArchivo('enero.xlsx', crearCuadranteEnero2027())
      ..irAPaso(PasoImportacion.personas)
      ..elegirPersona(7, 'p1');
    expect(cubit.state.personasRepetidas, <String>{'p1'});
    expect(cubit.state.puedeAvanzar, isFalse);
  });

  test('flujo completo: vista previa, código desconocido e importación', () async {
    cubit.seleccionarArchivo('enero.xlsx', crearCuadranteEnero2027());
    await cubit.irAPaso(PasoImportacion.vistaPrevia);

    expect(cubit.state.turnosExistentes, <String, int>{'p3': 12});
    expect(cubit.state.codigosPendientes, <String>['XX']);
    expect(cubit.state.puedeAvanzar, isFalse);

    cubit.asignarCodigo('XX', const CeldaLibre());
    expect(cubit.state.puedeAvanzar, isTrue);

    await cubit.importar();
    final SolicitudImportacionCuadrante enviada = repo.enviada!;
    expect(cubit.state.operacion, OperacionImportacion.importada);
    expect(enviada.anio, 2027);
    expect(enviada.mes, 1);
    expect(enviada.archivoNombre, 'enero.xlsx');
    expect(enviada.personalIds, unorderedEquals(<String>['p1', 'p2', 'p3', 'p4']));
    expect(enviada.turnos, hasLength(14));
    expect(enviada.ausencias, hasLength(7));
    // Solo se recuerda el nombre emparejado por aproximación
    expect(enviada.alias, <Map<String, dynamic>>[
      <String, dynamic>{'alias': 'J ANTONIO MARRERO', 'id_personal': 'p2'},
    ]);
  });

  group('lectura de foto con IA', () {
    const ImagenCuadrante foto = ImagenCuadrante(mediaType: 'image/jpeg', bytes: <int>[1, 2, 3], nombre: 'enero.jpg');

    test('convierte la lectura en hoja, marca dudosas y empareja', () async {
      await cubit.leerFotos(<ImagenCuadrante>[foto]);
      final ImportacionCuadranteState s = cubit.state;
      expect(repo.imagenesLeidas, <ImagenCuadrante>[foto]);
      expect(s.operacion, OperacionImportacion.ninguna);
      expect(s.desdeFoto, isTrue);
      expect(s.archivoNombre, 'enero.jpg');
      expect(s.hojaSeleccionada, 'Foto');
      expect(s.hojas, isEmpty);
      expect(s.hoja!.filas, hasLength(2));
      expect(s.hoja!.filas.first.codigos, <int, String>{1: 'N', 2: '6', 3: 'N'});
      expect(s.hoja!.totalDudosos, 1);
      expect(s.hoja!.avisos, <String>['La esquina inferior está cortada']);
      expect(s.seleccion, <int, String>{1: 'p1', 2: 'p2'});
      expect(s.puedeAvanzar, isTrue);
    });

    test('rechaza imágenes de más de 5 MB sin llamar a la IA', () async {
      final ImagenCuadrante grande = ImagenCuadrante(
        mediaType: 'image/png',
        bytes: List<int>.filled(ImportacionCuadranteCubit.maxBytesImagen + 1, 0),
      );
      await cubit.leerFotos(<ImagenCuadrante>[grande]);
      expect(repo.imagenesLeidas, isNull);
      expect(cubit.state.error, contains('5 MB'));
    });

    test('un fallo de la lectura deja el error y no avanza', () async {
      repo.errorLectura = const ImportacionCuadranteException('El servicio de IA está saturado');
      await cubit.leerFotos(<ImagenCuadrante>[foto]);
      expect(cubit.state.operacion, OperacionImportacion.ninguna);
      expect(cubit.state.error, contains('saturado'));
      expect(cubit.state.puedeAvanzar, isFalse);
    });
  });

  group('paso de vehículos', () {
    test('propone el habitual, no el de baja, y se puede cambiar', () async {
      cubit.seleccionarArchivo('enero.xlsx', crearCuadranteEnero2027());
      await cubit.irAPaso(PasoImportacion.vehiculos);
      final ImportacionCuadranteState s = cubit.state;

      expect(repo.consultaVehiculos, <DateTime>[DateTime(2026, 11, 2), DateTime(2027, 2)]);
      // MORA (p1) solo tiene bajas: no aparece
      expect(s.personasConTurnos, isNot(contains('p1')));
      expect(s.habituales['p2']!.idVehiculo, 'v1');
      expect(s.habituales['p2']!.otros, <String>['v2']);
      expect(s.vehiculos, <String, String>{'p2': 'v1'});

      cubit
        ..elegirVehiculo('p2', 'v2')
        ..elegirVehiculo('p4', 'v1');
      expect(cubit.state.vehiculos, <String, String>{'p2': 'v2', 'p4': 'v1'});

      // Volver al paso no pisa lo elegido
      await cubit.irAPaso(PasoImportacion.vehiculos);
      expect(cubit.state.vehiculos, <String, String>{'p2': 'v2', 'p4': 'v1'});
    });

    test('el vehículo elegido viaja en cada turno de la persona', () async {
      cubit.seleccionarArchivo('enero.xlsx', crearCuadranteEnero2027());
      await cubit.irAPaso(PasoImportacion.vehiculos);
      await cubit.irAPaso(PasoImportacion.vistaPrevia);
      cubit.asignarCodigo('XX', const CeldaLibre());
      await cubit.importar();

      final List<Map<String, dynamic>> turnos = repo.enviada!.turnos;
      bool de(Map<String, dynamic> t, String id) => t['id_personal'] == id;
      expect(
        turnos.where((Map<String, dynamic> t) => de(t, 'p2')).map((Map<String, dynamic> t) => t['id_vehiculo']).toSet(),
        <String>{'v1'},
      );
      expect(
        turnos
            .where((Map<String, dynamic> t) => de(t, 'p3'))
            .any((Map<String, dynamic> t) => t.containsKey('id_vehiculo')),
        isFalse,
      );
    });
  });
}
