import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/mi_cuadrante/presentation/cubit/mi_cuadrante_jornada.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _creado = DateTime(2026);

TurnoEntity _turno(String id, DateTime dia, String inicio, String fin) => TurnoEntity(
      id: id,
      idPersonal: 'p1',
      nombrePersonal: 'PRUEBA',
      tipoTurno: TipoTurno.manana,
      fechaInicio: dia,
      fechaFin: dia,
      horaInicio: inicio,
      horaFin: fin,
    );

RegistroHorarioEntity _fichaje(String tipo, DateTime cuando) => RegistroHorarioEntity(
      id: '$tipo-$cuando',
      createdAt: _creado,
      updatedAt: _creado,
      personalId: 'p1',
      tipo: tipo,
      fechaHora: cuando,
    );

void main() {
  group('emparejarFichajes', () {
    test('asocia entrada y salida a su turno, aunque se entre antes de hora', () {
      final DateTime dia = DateTime(2026, 12, 14);
      final Map<String, FichajeTurno> r = emparejarFichajes(
        <TurnoEntity>[_turno('t1', dia, '07:00', '15:00')],
        <RegistroHorarioEntity>[
          _fichaje('salida', DateTime(2026, 12, 14, 15, 12)),
          _fichaje('entrada', DateTime(2026, 12, 14, 6, 52)),
        ],
      );

      expect(r['t1']?.entrada, DateTime(2026, 12, 14, 6, 52));
      expect(r['t1']?.salida, DateTime(2026, 12, 14, 15, 12));
    });

    test('turno abierto: entrada sin salida', () {
      final DateTime dia = DateTime(2026, 12, 14);
      final Map<String, FichajeTurno> r = emparejarFichajes(
        <TurnoEntity>[_turno('t1', dia, '07:00', '15:00')],
        <RegistroHorarioEntity>[_fichaje('entrada', DateTime(2026, 12, 14, 7, 1))],
      );

      expect(r['t1']?.salida, isNull);
    });

    test('olvido de fichaje: manda la salida declarada, no la hora del cierre', () {
      final RegistroHorarioEntity entrada = _fichaje('entrada', DateTime(2026, 12, 14, 6, 50));
      final Map<String, FichajeTurno> r = emparejarFichajes(
        <TurnoEntity>[_turno('t1', DateTime(2026, 12, 14), '07:00', '15:00')],
        <RegistroHorarioEntity>[entrada, _fichaje('salida', DateTime(2026, 12, 14, 18, 55))],
        salidasDeclaradas: <String, DateTime>{entrada.id: DateTime(2026, 12, 14, 14, 55)},
      );

      expect(r['t1']?.salida, DateTime(2026, 12, 14, 14, 55));
      expect(r['t1']?.salidaDeclarada, isTrue);
    });

    test('no asocia fichajes de otro día', () {
      final Map<String, FichajeTurno> r = emparejarFichajes(
        <TurnoEntity>[_turno('t1', DateTime(2026, 12, 15), '07:00', '15:00')],
        <RegistroHorarioEntity>[
          _fichaje('entrada', DateTime(2026, 12, 14, 7)),
          _fichaje('salida', DateTime(2026, 12, 14, 15)),
        ],
      );

      expect(r, isEmpty);
    });
  });

  group('periodosAusencia', () {
    test('solo aprobadas, con el nombre del tipo; vacaciones como "Vacaciones"', () {
      final List<PeriodoAusencia> p = periodosAusencia(
        ausencias: <AusenciaEntity>[
          AusenciaEntity(
            id: 'a1',
            idPersonal: 'p1',
            idTipoAusencia: 'baja',
            fechaInicio: DateTime.utc(2026, 12, 10),
            fechaFin: DateTime.utc(2026, 12, 12),
            estado: EstadoAusencia.aprobada,
            activo: true,
            createdAt: _creado,
            updatedAt: _creado,
          ),
          AusenciaEntity(
            id: 'a2',
            idPersonal: 'p1',
            idTipoAusencia: 'ap',
            fechaInicio: DateTime.utc(2026, 12, 20),
            fechaFin: DateTime.utc(2026, 12, 20),
            estado: EstadoAusencia.pendiente,
            activo: true,
            createdAt: _creado,
            updatedAt: _creado,
          ),
        ],
        vacaciones: <VacacionesEntity>[
          VacacionesEntity(
            id: 'v1',
            idPersonal: 'p1',
            fechaInicio: DateTime.utc(2026, 12, 24),
            fechaFin: DateTime.utc(2026, 12, 26),
            diasSolicitados: 3,
            estado: 'aprobada',
            activo: true,
          ),
        ],
        tipos: <TipoAusenciaEntity>[
          TipoAusenciaEntity(
            id: 'baja',
            nombre: 'Baja médica',
            requiereAprobacion: false,
            requiereDocumento: true,
            color: '#000000',
            activo: true,
            createdAt: _creado,
            updatedAt: _creado,
          ),
        ],
      );

      expect(motivoAusenciaEn(p, DateTime(2026, 12, 12)), 'Baja médica');
      expect(motivoAusenciaEn(p, DateTime(2026, 12, 13)), isNull);
      expect(motivoAusenciaEn(p, DateTime(2026, 12, 20)), isNull);
      expect(motivoAusenciaEn(p, DateTime(2026, 12, 25)), 'Vacaciones');
    });
  });
}
