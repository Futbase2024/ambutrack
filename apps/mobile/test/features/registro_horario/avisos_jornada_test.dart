import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/registro_horario/domain/services/calculador_avisos_jornada.dart';
import 'package:ambutrack_mobile/features/registro_horario/presentation/cubit/finalizar_jornada_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime fin = DateTime(2026, 12, 8, 15);

  group('CalculadorAvisosJornada.calcular', () {
    test('turno 07-15 por defecto: previo 14:50, fin 15:00 y 6 avisos cada 15 min', () {
      final List<AvisoJornada> avisos = CalculadorAvisosJornada.calcular(
        finPrevisto: fin,
        config: const ConfigJornadaEntity(),
        ahora: DateTime(2026, 12, 8, 7),
      );

      expect(avisos, hasLength(8));
      expect(avisos.first.cuando, DateTime(2026, 12, 8, 14, 50));
      expect(avisos[1].cuando, fin);
      expect(avisos[2].cuando, DateTime(2026, 12, 8, 15, 15));
      expect(avisos.last.cuando, DateTime(2026, 12, 8, 16, 30));
      expect(avisos.last.titulo, 'Fuera de horario: +1 h 30 min');
      expect(avisos.map((AvisoJornada a) => a.indice).toSet(), hasLength(8));
    });

    test('solo programa los avisos futuros (reprogramar con la jornada ya excedida)', () {
      final List<AvisoJornada> avisos = CalculadorAvisosJornada.calcular(
        finPrevisto: fin,
        config: const ConfigJornadaEntity(),
        ahora: DateTime(2026, 12, 8, 15, 20),
      );

      expect(avisos.first.cuando, DateTime(2026, 12, 8, 15, 30));
      expect(avisos, hasLength(5));
    });

    test('sin aviso previo y con intervalo personalizado', () {
      final List<AvisoJornada> avisos = CalculadorAvisosJornada.calcular(
        finPrevisto: fin,
        config: const ConfigJornadaEntity(avisoPrevioMin: 0, intervaloMin: 30, maxAvisos: 2),
        ahora: DateTime(2026, 12, 8, 7),
      );

      expect(avisos.map((AvisoJornada a) => a.cuando), <DateTime>[
        fin,
        DateTime(2026, 12, 8, 15, 30),
        DateTime(2026, 12, 8, 16),
      ]);
    });

    test('limita el número de avisos al rango de IDs reservado', () {
      final List<AvisoJornada> avisos = CalculadorAvisosJornada.calcular(
        finPrevisto: fin,
        config: const ConfigJornadaEntity(maxAvisos: 100),
        ahora: DateTime(2026, 12, 8, 7),
      );

      expect(avisos.length, CalculadorAvisosJornada.maxAvisosTotales);
    });
  });

  group('CalculadorAvisosJornada utilidades', () {
    test('minutosExceso nunca es negativo', () {
      expect(CalculadorAvisosJornada.minutosExceso(fin, DateTime(2026, 12, 8, 14)), 0);
      expect(CalculadorAvisosJornada.minutosExceso(fin, DateTime(2026, 12, 8, 15, 52)), 52);
    });

    test('formatearMinutos', () {
      expect(CalculadorAvisosJornada.formatearMinutos(45), '45 min');
      expect(CalculadorAvisosJornada.formatearMinutos(60), '1 h');
      expect(CalculadorAvisosJornada.formatearMinutos(95), '1 h 35 min');
    });
  });

  group('ExcesoDeclarado.error', () {
    test('exige motivo', () {
      expect(const ExcesoDeclarado().error, isNotNull);
    });

    test('"Otro" exige explicación', () {
      expect(const ExcesoDeclarado(motivo: MotivoExcesoJornada.otro, detalle: '  ').error, isNotNull);
      expect(const ExcesoDeclarado(motivo: MotivoExcesoJornada.otro, detalle: 'Repostaje').error, isNull);
    });

    test('"Olvidé fichar" exige la hora real de salida', () {
      expect(const ExcesoDeclarado(motivo: MotivoExcesoJornada.olvidoFichar).error, isNotNull);
      expect(ExcesoDeclarado(motivo: MotivoExcesoJornada.olvidoFichar, horaSalida: fin).error, isNull);
    });

    test('servicio en curso es suficiente', () {
      expect(const ExcesoDeclarado(motivo: MotivoExcesoJornada.servicioEnCurso).error, isNull);
    });
  });
}
