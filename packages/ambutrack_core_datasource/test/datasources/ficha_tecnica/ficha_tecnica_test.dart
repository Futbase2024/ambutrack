import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_core_datasource/src/datasources/ficha_tecnica/models/lectura_ficha_tecnica_model.dart';
import 'package:ambutrack_core_datasource/src/datasources/vehiculos/models/ficha_tecnica_vehiculo_supabase_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PeriodicidadItv', () {
    final DateTime matriculacion = DateTime(2026, 5, 12);

    test('primera ITV al año de la matriculación', () {
      expect(PeriodicidadItv.proxima(matriculacion: matriculacion), DateTime(2027, 5, 12));
    });

    test('anual mientras el vehículo tiene menos de 5 años', () {
      expect(
        PeriodicidadItv.proxima(matriculacion: matriculacion, ultimaItv: DateTime(2030, 5, 1)),
        DateTime(2031, 5, 1),
      );
    });

    test('semestral a partir de los 5 años', () {
      expect(
        PeriodicidadItv.proxima(matriculacion: matriculacion, ultimaItv: DateTime(2031, 6, 1)),
        DateTime(2031, 12, 1),
      );
    });
  });

  group('LecturaFichaTecnicaModel', () {
    // Respuesta de leer-ficha-tecnica con la tarjeta de la Crafter de ejemplo
    final Map<String, dynamic> json = <String, dynamic>{
      'campos': <String, dynamic>{
        'matricula': '2160NNY',
        'matricula_origen': 'etiqueta',
        'numero_bastidor': 'WV1ZZZSY7S9060365',
        'marca': 'VOLKSWAGEN',
        'modelo': 'CRAFTER 2017 L2H2',
        'potencia_kw': '130',
        'cilindrada_cc': '1968',
        'mma_kg': '4000',
        'altura_mm': '2690',
        'plazas_sentado': '5',
        'plazas_camilla': '1',
        'color': '',
        'fecha_emision': '2026-05-12',
      },
      'anio_fabricacion': 2025,
      'inspecciones': <Map<String, dynamic>>[
        <String, dynamic>{'fecha': '2027-05-10', 'valida_hasta': '2028-05-10'},
        <String, dynamic>{'fecha': 'ilegible', 'valida_hasta': ''},
      ],
      'campos_dudosos': <String>['matricula'],
      'avisos': <String>[],
    };

    test('convierte textos, números y fechas', () {
      final LecturaFichaTecnicaEntity l = LecturaFichaTecnicaModel(json).toEntity();
      expect(l.matricula, '2160NNY');
      expect(l.matriculaDeEtiqueta, isTrue);
      expect(l.potenciaKw, 130);
      expect(l.potenciaCv, 177);
      expect(l.mmaKg, 4000);
      expect(l.plazasCamilla, 1);
      expect(l.color, isNull);
      expect(l.fechaEmision, DateTime(2026, 5, 12));
      expect(l.anioFabricacion, 2025);
      expect(l.inspecciones, hasLength(1));
      expect(l.ultimaInspeccion?.validaHasta, DateTime(2028, 5, 10));
      expect(l.camposDudosos, contains('matricula'));
    });
  });

  group('FichaTecnicaVehiculoSupabaseModel', () {
    test('ida y vuelta con las columnas de tvehiculos', () {
      final FichaTecnicaVehiculo ficha = FichaTecnicaVehiculo(
        potenciaCv: 177,
        mmaKg: 4000,
        nivelEmisiones: 'EURO 6EA',
        fechaPrimeraMatriculacion: DateTime(2026, 5, 20),
      );
      final Map<String, dynamic> fila = FichaTecnicaVehiculoSupabaseModel.toJson(ficha);
      expect(fila['fecha_primera_matriculacion'], '2026-05-20');
      expect(FichaTecnicaVehiculoSupabaseModel.fromJson(fila), ficha);
      expect(ficha.potenciaKw, 130);
    });

    test('null si el SELECT no trae columnas de la ficha', () {
      expect(FichaTecnicaVehiculoSupabaseModel.fromJson(<String, dynamic>{'id': 'x'}), isNull);
    });
  });
}
