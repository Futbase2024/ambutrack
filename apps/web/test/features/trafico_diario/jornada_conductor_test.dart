import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_avisos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_resumen.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_fases.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _dia = DateTime(2026, 12, 4);

TrasladoEntity _t(
  String id,
  int hora, {
  String conductor = 'c1',
  String estado = 'asignado',
  int minuto = 0,
  int? duracion,
  DateTime? enOrigen,
}) {
  return TrasladoEntity(
    id: id,
    fecha: _dia,
    horaProgramada: DateTime(2026, 12, 4, hora, minuto),
    estado: estado,
    idPersonalConductor: conductor,
    duracionEstimadaMinutos: duracion,
    fechaEnOrigen: enOrigen,
  );
}

RecursoTurno _recurso({FichajeTurno? fichaje}) => RecursoTurno(
  idConductor: 'c1',
  nombreConductor: 'MARÍA GARCÍA LÓPEZ',
  idVehiculo: 'v1',
  matricula: '0538MYC',
  inicio: DateTime(2026, 12, 4, 7),
  fin: DateTime(2026, 12, 4, 15),
  fichaje: fichaje,
  fichajesCargados: true,
);

void main() {
  group('JornadaConductorResumen', () {
    test('toma solo los traslados del conductor, ordenados y separa los cancelados', () {
      final JornadaConductorResumen r = JornadaConductorResumen.desde(
        recurso: _recurso(),
        todos: <TrasladoEntity>[
          _t('b', 12),
          _t('a', 8, estado: 'finalizado'),
          _t('x', 9, conductor: 'otro'),
          _t('c', 10, estado: 'cancelado'),
          _t('d', 9, estado: 'en_transito'),
        ],
      );
      expect(r.traslados.map((TrasladoEntity t) => t.id), <String>['a', 'd', 'b']);
      expect(r.cancelados.map((TrasladoEntity t) => t.id), <String>['c']);
      expect(r.realizados, 1);
      expect(r.enCurso, 1);
      expect(r.pendientes, 1);
      expect(r.reasignables.single.id, 'b');
    });

    test('la ocupación funde los tramos solapados y no cuenta dos veces', () {
      final JornadaConductorResumen r = JornadaConductorResumen.desde(
        recurso: _recurso(),
        todos: <TrasladoEntity>[
          _t('a', 8, duracion: 60), // 8:00-9:00
          _t('b', 8, minuto: 30, duracion: 60), // 8:30-9:30 (solapa 30 min)
          _t('c', 14, minuto: 30, duracion: 60), // 14:30-15:30 (se recorta a 15:00)
        ],
      );
      expect(r.ocupado, const Duration(minutes: 120));
      expect(r.libre, const Duration(hours: 6));
      expect(r.ocupacion, 25);
    });

    test('retraso de recogida: llegada al origen frente a la hora programada', () {
      expect(JornadaConductorResumen.retrasoRecogida(_t('a', 8, enOrigen: DateTime(2026, 12, 4, 8, 7))), 7);
      expect(JornadaConductorResumen.retrasoRecogida(_t('a', 8)), isNull);
    });
  });

  group('JornadaAvisos', () {
    test('incluye solapes, fichaje tardío, checklist sin hacer y alertas del vehículo', () {
      final RecursoTurno recurso = _recurso(fichaje: FichajeTurno(entrada: DateTime(2026, 12, 4, 7, 38)));
      final List<TrasladoEntity> todos = <TrasladoEntity>[_t('a', 8, minuto: 45), _t('b', 9)];
      final DateTime ahora = DateTime(2026, 12, 4, 9, 30);
      final List<AvisoJornada> avisos = JornadaAvisos.calcular(
        resumen: JornadaConductorResumen.desde(recurso: recurso, todos: todos),
        analisis: PlanificacionAnalisis(traslados: todos, recursos: <RecursoTurno>[recurso], ahora: ahora),
        ahora: ahora,
        extras: JornadaExtras(
          checklistConsultado: true,
          ultimaUbicacion: UbicacionVehiculoEntity(
            vehiculoId: 'v1',
            timestamp: DateTime(2026, 12, 4, 9, 25),
            latitud: 36.5,
            longitud: -6.2,
            enServicio: true,
          ),
          alertasVehiculo: <AlertaMantenimientoEntity>[
            AlertaMantenimientoEntity(
              id: 'al1',
              tipo: TipoAlertaMantenimiento.itv,
              severidad: SeveridadAlertaMantenimiento.aviso,
              estado: EstadoAlertaMantenimiento.activa,
              detalle: 'ITV próxima a vencer',
              dias: 12,
              esPlazo: true,
              primeraDeteccion: DateTime(2026, 12),
            ),
          ],
        ),
      );
      final List<String> textos = avisos.map((AvisoJornada a) => a.texto).toList();
      expect(textos.where((String t) => t.contains('Se solapa')), hasLength(2));
      expect(textos, contains('Fichó a las 07:38 (38 min tarde)'));
      expect(textos, contains('Checklist pre-servicio del vehículo sin hacer hoy'));
      expect(textos, contains('ITV próxima a vencer (en 12 días)'));
      expect(textos.any((String t) => t.contains('GPS')), isFalse);
      // Primero los críticos
      expect(avisos.first.nivel, NivelAviso.critico);
    });

    test('avisa del GPS sin señal estando en turno', () {
      final RecursoTurno recurso = _recurso(fichaje: FichajeTurno(entrada: DateTime(2026, 12, 4, 7)));
      final DateTime ahora = DateTime(2026, 12, 4, 10);
      final List<AvisoJornada> avisos = JornadaAvisos.calcular(
        resumen: JornadaConductorResumen.desde(recurso: recurso, todos: const <TrasladoEntity>[]),
        analisis: PlanificacionAnalisis(
          traslados: const <TrasladoEntity>[],
          recursos: <RecursoTurno>[recurso],
          ahora: ahora,
        ),
        ahora: ahora,
        extras: JornadaExtras(
          checklistConsultado: true,
          checklistHoy: DateTime(2026, 12, 4, 7, 5),
          ultimaUbicacion: UbicacionVehiculoEntity(
            vehiculoId: 'v1',
            timestamp: DateTime(2026, 12, 4, 9),
            latitud: 36.5,
            longitud: -6.2,
            enServicio: true,
          ),
        ),
      );
      expect(avisos.map((AvisoJornada a) => a.texto), <String>['GPS sin señal desde las 09:00']);
    });
  });

  group('JornadaFases', () {
    test('desfase de recogida en palabras', () {
      expect(JornadaFases.textoDesfase(_t('a', 8, enOrigen: DateTime(2026, 12, 4, 8, 7))), '7 min tarde');
      expect(JornadaFases.textoDesfase(_t('a', 8, enOrigen: DateTime(2026, 12, 4, 7, 4))), '56 min antes');
      expect(JornadaFases.textoDesfase(_t('a', 8, enOrigen: DateTime(2026, 12, 4, 8))), 'en hora');
      expect(JornadaFases.textoDesfase(_t('a', 8)), '');
    });

    test('duración real desde la llegada al origen hasta el fin', () {
      final TrasladoEntity t = TrasladoEntity(
        id: 'x',
        fechaEnOrigen: DateTime(2026, 12, 4, 8),
        fechaFinalizado: DateTime(2026, 12, 4, 8, 42),
      );
      expect(JornadaFases.duracionReal(t), 42);
    });

    test('lee la posición guardada por la app', () {
      final TrasladoEntity t = TrasladoEntity(
        id: 'x',
        fechaEnOrigen: DateTime(2026, 12, 4, 8),
        ubicacionEnOrigen: const <String, dynamic>{'lat': 36.46, 'lng': -6.17, 'precision': 10},
      );
      final HitoTraslado enOrigen = JornadaFases.hitos(t).firstWhere((HitoTraslado h) => h.etiqueta == 'En origen');
      expect(enOrigen.posicion?.latitude, 36.46);
      expect(enOrigen.posicion?.longitude, -6.17);
    });
  });
}
