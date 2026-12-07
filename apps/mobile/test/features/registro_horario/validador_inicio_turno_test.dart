import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/registro_horario/domain/services/registro_horario_builder.dart';
import 'package:ambutrack_mobile/features/registro_horario/domain/services/validador_inicio_turno.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _hoy = DateTime(2026, 12, 3, 7);

VehiculoEntity _vehiculo({DateTime? itv, DateTime? seguro, DateTime? homologacion}) => VehiculoEntity(
  id: 'v1',
  createdAt: _hoy,
  updatedAt: _hoy,
  matricula: '1234ABC',
  tipoVehiculo: 'SVB',
  categoria: 'A',
  marca: 'M',
  modelo: 'X',
  anioFabricacion: 2020,
  numeroBastidor: 'B',
  estado: VehiculoEstado.values.first,
  empresaId: 'e1',
  proximaItv: itv ?? DateTime(2027, 6, 1),
  fechaVencimientoSeguro: seguro ?? DateTime(2027, 6, 1),
  homologacionSanitaria: 'H',
  fechaVencimientoHomologacion: homologacion ?? DateTime(2027, 6, 1),
);

DocumentoPersonalEntity _doc(TipoDocumentoPersonal tipo, DateTime caducidad) =>
    DocumentoPersonalEntity(id: tipo.name, personalId: 'p1', tipo: tipo, fechaCaducidad: caducidad);

void main() {
  group('documentación del vehículo', () {
    test('todo en vigor: sin avisos', () {
      expect(ValidadorInicioTurno.documentacionVehiculo(_vehiculo(), _hoy), isEmpty);
    });

    test('ITV caducada bloquea; seguro a 15 días solo avisa; el día 16 ya no', () {
      final List<AvisoInicioTurno> a = ValidadorInicioTurno.documentacionVehiculo(
        _vehiculo(itv: DateTime(2026, 12, 2), seguro: DateTime(2026, 12, 18), homologacion: DateTime(2026, 12, 19)),
        _hoy,
      );
      expect(a, hasLength(2));
      expect(a.first.bloquea, isTrue);
      expect(a.first.mensaje, contains('ITV'));
      expect(a.last.bloquea, isFalse);
      expect(a.last.mensaje, contains('seguro'));
    });

    test('caduca hoy: aviso, no bloqueo', () {
      final List<AvisoInicioTurno> a = ValidadorInicioTurno.documentacionVehiculo(_vehiculo(itv: _hoy), _hoy);
      expect(a.single.bloquea, isFalse);
    });
  });

  group('documentación personal', () {
    final List<DocumentoPersonalEntity> carnetCaducado = <DocumentoPersonalEntity>[
      _doc(TipoDocumentoPersonal.carnetConducir, DateTime(2026, 11, 1)),
    ];

    test('carnet caducado bloquea al conductor', () {
      final List<AvisoInicioTurno> a = ValidadorInicioTurno.documentacionPersonal(
        carnetCaducado,
        esConductor: true,
        ahora: _hoy,
      );
      expect(a.single.bloquea, isTrue);
    });

    test('carnet caducado solo avisa a quien no conduce', () {
      final List<AvisoInicioTurno> a = ValidadorInicioTurno.documentacionPersonal(
        carnetCaducado,
        esConductor: false,
        ahora: _hoy,
      );
      expect(a.single.bloquea, isFalse);
    });

    test('documento a punto de caducar avisa con la fecha', () {
      final List<AvisoInicioTurno> a = ValidadorInicioTurno.documentacionPersonal(
        <DocumentoPersonalEntity>[_doc(TipoDocumentoPersonal.otro, DateTime(2026, 12, 20))],
        esConductor: true,
        ahora: _hoy,
      );
      expect(a.single.mensaje, contains('20/12/2026'));
    });
  });

  group('kilometraje', () {
    test('menor que el último registrado bloquea', () {
      expect(ValidadorInicioTurno.kilometraje(1000, 1500)?.bloquea, isTrue);
    });

    test('más de 2.000 km de salto avisa', () {
      expect(ValidadorInicioTurno.kilometraje(3600, 1500)?.bloquea, isFalse);
    });

    test('normal o sin datos: nada', () {
      expect(ValidadorInicioTurno.kilometraje(1600, 1500), isNull);
      expect(ValidadorInicioTurno.kilometraje(null, 1500), isNull);
      expect(ValidadorInicioTurno.kilometraje(1600, null), isNull);
    });
  });

  test('distancia a la base (Haversine): ~111 km por grado de latitud', () {
    final int d = ValidadorInicioTurno.distanciaMetros(37, -5.98, 38, -5.98);
    expect(d, inInclusiveRange(111000, 111400));
    expect(ValidadorInicioTurno.distanciaMetros(37.38, -5.98, 37.38, -5.98), 0);
  });

  test('duración de jornada', () {
    expect(RegistroHorarioBuilder.duracion(const Duration(hours: 8, minutes: 5)), '8h 05m');
  });
}
