import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/widgets/estado_traslado_ui.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/widgets/historico/historico_filtro.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/widgets/lista/servicios_filtro.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/widgets/traslado_formato.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EstadoTrasladoUi.siguiente', () {
    test('recorre el flujo completo del técnico', () {
      EstadoTraslado? e = EstadoTraslado.enviado;
      final List<EstadoTraslado> flujo = <EstadoTraslado>[];
      while ((e = e!.siguiente) != null) {
        flujo.add(e!);
      }
      expect(flujo, <EstadoTraslado>[
        EstadoTraslado.recibidoConductor,
        EstadoTraslado.enOrigen,
        EstadoTraslado.saliendoOrigen,
        EstadoTraslado.enDestino,
        EstadoTraslado.finalizado,
      ]);
    });

    test('en tránsito continúa a destino (antes la tarjeta no ofrecía acción)', () {
      expect(EstadoTraslado.enTransito.siguiente, EstadoTraslado.enDestino);
    });

    test('estados finales no tienen siguiente', () {
      expect(EstadoTraslado.finalizado.siguiente, isNull);
      expect(EstadoTraslado.cancelado.siguiente, isNull);
    });

    test('el icono de recibido es el mismo para el alias y el valor real', () {
      expect(EstadoTraslado.recibido.icono, EstadoTraslado.recibidoConductor.icono);
    });
  });

  group('ServiciosFiltro.activosDeHoy', () {
    final DateTime ahora = DateTime(2026, 11, 26, 9);

    TrasladoEntity t(String id, String estado, DateTime fecha, {int? hora}) => TrasladoEntity(
          id: id,
          estado: estado,
          fecha: fecha,
          horaProgramada: hora == null ? null : DateTime(2026, 11, 26, hora),
        );

    test('solo hoy y en curso, ordenado por hora (sin hora al final)', () {
      final List<TrasladoEntity> r = ServiciosFiltro.activosDeHoy(<TrasladoEntity>[
        t('tarde', 'enviado', ahora, hora: 17),
        t('fin', 'finalizado', ahora, hora: 8),
        t('ayer', 'enviado', ahora.subtract(const Duration(days: 1)), hora: 8),
        t('sinhora', 'en_origen', ahora),
        t('manana', 'recibido_conductor', ahora, hora: 8),
      ], ahora: ahora);

      expect(r.map((TrasladoEntity x) => x.id), <String>['manana', 'tarde', 'sinhora']);
    });

    test('contadores de hoy (activos, totales)', () {
      final (int activos, int total) = ServiciosFiltro.contadoresDeHoy(<TrasladoEntity>[
        t('a', 'enviado', ahora),
        t('b', 'finalizado', ahora),
        t('c', 'enviado', ahora.subtract(const Duration(days: 2))),
      ], ahora: ahora);
      expect((activos, total), (1, 2));
    });
  });

  group('ServiciosFiltro.proximosParaInicio', () {
    final DateTime ahora = DateTime(2026, 12, 3, 16);

    TrasladoEntity t(String id, String estado, DateTime fecha, int hora, {int minuto = 0}) => TrasladoEntity(
          id: id,
          estado: estado,
          fecha: fecha,
          horaProgramada: DateTime(1970, 1, 1, hora, minuto),
        );

    test('NO muestra un pendiente de otro día aunque su hora sea anterior (caso real 25/11 vs 03/12)', () {
      final List<TrasladoEntity> r = ServiciosFiltro.proximosParaInicio(<TrasladoEntity>[
        t('viejo_25_11', 'asignado', DateTime(2026, 11, 25), 8, minuto: 45),
        t('hoy', 'recibido_conductor', DateTime(2026, 12, 3), 9),
      ], ahora: ahora);
      expect(r.map((TrasladoEntity x) => x.id), <String>['hoy']);
    });

    test('mantiene el en marcha de ayer (cruza medianoche) y lo pone primero', () {
      final List<TrasladoEntity> r = ServiciosFiltro.proximosParaInicio(<TrasladoEntity>[
        t('hoy', 'asignado', DateTime(2026, 12, 3), 8),
        t('ayer_en_marcha', 'en_destino', DateTime(2026, 12, 2), 23, minuto: 30),
        t('hoy_fin', 'finalizado', DateTime(2026, 12, 3), 7),
      ], ahora: ahora);
      expect(r.map((TrasladoEntity x) => x.id), <String>['ayer_en_marcha', 'hoy']);
    });

    test('esDeHoy', () {
      expect(ServiciosFiltro.esDeHoy(t('a', 'asignado', DateTime(2026, 12, 3), 9), ahora: ahora), isTrue);
      expect(ServiciosFiltro.esDeHoy(t('b', 'asignado', DateTime(2026, 11, 25), 9), ahora: ahora), isFalse);
    });
  });

  group('HistoricoFiltro', () {
    test('rango inclusivo, solo con incidencia y día más reciente primero', () {
      final List<TrasladoEntity> r = HistoricoFiltro.aplicar(
        <TrasladoEntity>[
          TrasladoEntity(id: 'viejo', estado: 'finalizado', fecha: DateTime(2026, 11, 1)),
          TrasladoEntity(id: 'nuevo', estado: 'finalizado', fecha: DateTime(2026, 11, 20, 15)),
          TrasladoEntity(id: 'fuera', estado: 'finalizado', fecha: DateTime(2026, 10, 1)),
          TrasladoEntity(id: 'otro', estado: 'cancelado', fecha: DateTime(2026, 11, 10)),
        ],
        desde: DateTime(2026, 11, 1),
        hasta: DateTime(2026, 11, 20),
        conIncidencia: <String>{'viejo', 'nuevo', 'fuera'},
      );
      expect(r.map((TrasladoEntity x) => x.id), <String>['nuevo', 'viejo']);
    });

    test('busca por paciente sin distinguir tildes ni mayúsculas', () {
      final List<TrasladoEntity> r = HistoricoFiltro.aplicar(
        <TrasladoEntity>[
          TrasladoEntity(id: 'a', paciente: _paciente('LUCÍA', 'FERNÁNDEZ'), fecha: DateTime(2026, 12, 7)),
          TrasladoEntity(id: 'b', paciente: _paciente('MANUEL', 'NAVARRO'), fecha: DateTime(2026, 12, 7)),
        ],
        desde: DateTime(2026, 12, 1),
        hasta: DateTime(2026, 12, 8),
        busqueda: 'lucia',
      );
      expect(r.map((TrasladoEntity x) => x.id), <String>['a']);
    });

    test('agrupa por día con la hora ascendente dentro del día', () {
      final List<TrasladoEntity> ordenados = HistoricoFiltro.aplicar(
        <TrasladoEntity>[
          TrasladoEntity(id: 'tarde', fecha: DateTime(2026, 12, 7), horaProgramada: DateTime(2026, 12, 7, 12, 30)),
          TrasladoEntity(id: 'pronto', fecha: DateTime(2026, 12, 7), horaProgramada: DateTime(2026, 12, 7, 8, 15)),
          TrasladoEntity(id: 'domingo', fecha: DateTime(2026, 12, 6), horaProgramada: DateTime(2026, 12, 6, 9)),
        ],
        desde: DateTime(2026, 12, 1),
        hasta: DateTime(2026, 12, 8),
      );
      final List<HistoricoGrupoDia> grupos = HistoricoFiltro.agruparPorDia(ordenados);
      expect(grupos, hasLength(2));
      expect(grupos.first.traslados.map((TrasladoEntity x) => x.id), <String>['pronto', 'tarde']);
      expect(HistoricoFiltro.tituloDia(grupos.first.dia, 2), 'Lunes 7 dic · 2 servicios');
    });

    test('etiquetas de rango y mes anterior', () {
      expect(HistoricoFiltro.etiquetaRango(DateTime(2026, 12, 1), DateTime(2026, 12, 8)), '1–8 dic 2026');
      expect(HistoricoFiltro.etiquetaRango(DateTime(2026, 11, 28), DateTime(2026, 12, 8)), '28 nov – 8 dic 2026');
      final ({DateTime desde, DateTime hasta}) anterior = HistoricoFiltro.mesAnterior(DateTime(2026, 1, 15));
      expect(anterior.desde, DateTime(2025, 12));
      expect(anterior.hasta, DateTime(2025, 12, 31));
    });
  });

  group('TrasladoFormato.relativa', () {
    final DateTime ahora = DateTime(2026, 11, 26, 10);

    test('cita futura y pasada', () {
      final TrasladoEntity futura = TrasladoEntity(id: 'a', fecha: ahora, horaProgramada: DateTime(2026, 11, 26, 10, 12));
      final TrasladoEntity pasada = TrasladoEntity(id: 'b', fecha: ahora, horaProgramada: DateTime(2026, 11, 26, 8, 30));
      expect(TrasladoFormato.relativa(futura, ahora: ahora), 'en 12 min');
      expect(TrasladoFormato.relativa(pasada, ahora: ahora), 'hace 1 h 30 min');
    });

    test('sin hora o muy lejana devuelve null', () {
      expect(TrasladoFormato.relativa(const TrasladoEntity(id: 'x'), ahora: ahora), isNull);
      final TrasladoEntity lejana = TrasladoEntity(id: 'y', fecha: DateTime(2026, 11, 28), horaProgramada: DateTime(2026, 11, 28, 10));
      expect(TrasladoFormato.relativa(lejana, ahora: ahora), isNull);
    });
  });
}

PacienteEntity _paciente(String nombre, String apellido) => PacienteEntity(
      id: nombre,
      nombre: nombre,
      primerApellido: apellido,
      tipoDocumento: 'DNI',
      documento: '00000000T',
      sexo: 'MUJER',
      fechaNacimiento: DateTime(1950),
    );
