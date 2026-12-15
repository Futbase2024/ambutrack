import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/datos_listado_personal.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/preparador_importacion_personal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const PreparadorImportacionPersonal preparador = PreparadorImportacionPersonal();

  group('NormalizadorPersonal', () {
    test('normaliza y valida DNI y NIE', () {
      expect(NormalizadorPersonal.dni('20.071.665.W'), '20071665W');
      expect(NormalizadorPersonal.dni('75748340-w'), '75748340W');
      expect(NormalizadorPersonal.dniValido('31682324P'), isTrue);
      expect(NormalizadorPersonal.dniValido('44048456'), isFalse);
      expect(NormalizadorPersonal.dniValido('X1234567L'), isTrue);
    });

    test('la clave de nombre no depende del orden ni de las tildes', () {
      expect(
        NormalizadorPersonal.claveNombre('AIDA', 'ORTEGA PEREZ'),
        NormalizadorPersonal.claveNombre('Aída', 'Ortega Pérez'),
      );
    });
  });

  group('DatosLimpiosPersonal', () {
    test('reparte móvil y fijo y descarta e-mail y teléfono incompletos', () {
      final DatosLimpiosPersonal d = DatosLimpiosPersonal.de(
        const FilaListadoPersonal(
          nombre: 'LUIS',
          apellidos: 'RAMIRO CRUZ',
          telefono1: '617370988',
          telefono2: '2030',
          email: 'MONICAMANSILLATORAL@GMAIL.',
        ),
      );
      expect(d.movil, '617370988');
      expect(d.telefono, isNull);
      expect(d.email, isNull);
      expect(d.avisos, hasLength(2));
    });

    test('fijo en teléfono y móvil en móvil', () {
      final DatosLimpiosPersonal d = DatosLimpiosPersonal.de(
        const FilaListadoPersonal(nombre: 'A', apellidos: 'B', telefono1: '956396903', telefono2: '606918689'),
      );
      expect(d.telefono, '956396903');
      expect(d.movil, '606918689');
    });
  });

  group('PreparadorImportacionPersonal', () {
    const PersonalExistenteEntity aida = PersonalExistenteEntity(
      id: 'p1',
      nombre: 'AIDA',
      apellidos: 'ORTEGA PEREZ',
      dni: '31687067S',
    );
    const PersonalExistenteEntity angel =
        PersonalExistenteEntity(id: 'p2', nombre: 'ANGEL', apellidos: 'ALVAREZ QUINTERO');
    const PersonalExistenteEntity sergio = PersonalExistenteEntity(
      id: 'p3',
      nombre: 'SERGIO',
      apellidos: 'ABUIN CAMACHO',
      dni: '31682324P',
      telefono: '956396903',
    );

    test('detecta existentes por DNI y por nombre, y nuevas', () {
      final List<FilaRevision> filas = preparador.preparar(
        const <FilaListadoPersonal>[
          FilaListadoPersonal(nombre: 'SERGIO', apellidos: 'ABUIN CAMACHO', dni: '31682324P', nass: '11/00755514/41'),
          FilaListadoPersonal(nombre: 'ANGEL', apellidos: 'ALVAREZ QUINTERO', dni: '44036742E'),
          FilaListadoPersonal(nombre: 'ALBA', apellidos: 'BREA REYES', dni: '77397137K', telefono1: '665384747'),
          FilaListadoPersonal(nombre: 'RAQUEL', apellidos: 'TIRADO DIAZ'),
        ],
        const <PersonalExistenteEntity>[aida, angel, sergio],
      );
      expect(filas[0].estado, EstadoFilaImportacion.existente);
      expect(filas[0].coincidePorDni, isTrue);
      expect(filas[0].camposACompletar, <String>['NASS']);
      expect(filas[1].estado, EstadoFilaImportacion.existente);
      expect(filas[1].camposACompletar, contains('DNI'));
      expect(filas[2].estado, EstadoFilaImportacion.nueva);
      expect(filas[3].estado, EstadoFilaImportacion.soloNombre);
      expect(PreparadorImportacionPersonal.seleccionPorDefecto(filas), <int>{2});
    });

    test('mismo nombre con otro DNI se trata como nueva con aviso', () {
      final List<FilaRevision> filas = preparador.preparar(
        const <FilaListadoPersonal>[FilaListadoPersonal(nombre: 'AIDA', apellidos: 'ORTEGA PEREZ', dni: '44036742E')],
        const <PersonalExistenteEntity>[aida],
      );
      expect(filas.single.estado, EstadoFilaImportacion.nueva);
      expect(filas.single.avisos.join(), contains('otro DNI'));
    });

    test('en las repetidas se queda la fila con más datos', () {
      final List<FilaRevision> filas = preparador.preparar(
        const <FilaListadoPersonal>[
          FilaListadoPersonal(nombre: 'FERNANDO', apellidos: 'PANET GARCIA', dni: '75770486E', telefono2: '648795899'),
          FilaListadoPersonal(nombre: 'FERNANDO', apellidos: 'PANET GARCIA', dni: '75770486-E'),
        ],
        const <PersonalExistenteEntity>[],
      );
      expect(filas[0].estado, EstadoFilaImportacion.nueva);
      expect(filas[1].estado, EstadoFilaImportacion.repetida);
      expect(filas[1].repetidaDe, 0);
      expect(filas[1].seleccionable, isFalse);
    });

    test('una existente se manda como completar con su id', () {
      final FilaRevision fila = preparador.preparar(
        const <FilaListadoPersonal>[
          FilaListadoPersonal(nombre: 'angel', apellidos: 'alvarez quintero', dni: '44036742e'),
        ],
        const <PersonalExistenteEntity>[angel],
      ).single;
      final PersonaImportarEntity p = fila.aPersona();
      expect(p.accion, AccionImportacionPersonal.completar);
      expect(p.personalId, 'p2');
      expect(p.nombre, 'ANGEL');
      expect(p.dni, '44036742E');
    });
  });
}
