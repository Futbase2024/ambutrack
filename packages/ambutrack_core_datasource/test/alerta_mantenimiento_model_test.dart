import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_core_datasource/src/datasources/alertas_mantenimiento/models/alerta_mantenimiento_supabase_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AlertaMantenimientoSupabaseModel', () {
    test('lee la fila con los joins de vehículo y gestor', () {
      final AlertaMantenimientoEntity a = AlertaMantenimientoSupabaseModel.fromJson(<String, dynamic>{
        'id': 'id-1',
        'tipo': 'orden_abierta',
        'severidad': 'critica',
        'estado': 'pospuesta',
        'detalle': 'Orden OR-2026-0001 lleva 25 días en taller (Abierta)',
        'dias': 25,
        'es_plazo': false,
        'pospuesta_hasta': '2026-12-20',
        'datos': <String, dynamic>{'Nº orden': 'OR-2026-0001', 'Taller': null},
        'primera_deteccion': '2026-11-01T05:00:00+00:00',
        'tvehiculos': <String, dynamic>{'matricula': '1234ABC'},
        'gestor': <String, dynamic>{'nombre': 'Ana', 'apellidos': 'Pérez'},
        'gestionada_at': '2026-12-03T09:00:00+00:00',
      }).toEntity();

      expect(a.tipo, TipoAlertaMantenimiento.ordenAbierta);
      expect(a.severidad, SeveridadAlertaMantenimiento.critica);
      expect(a.estado, EstadoAlertaMantenimiento.pospuesta);
      expect(a.vehiculoMatricula, '1234ABC');
      expect(a.gestionadaPorNombre, 'ANA PÉREZ');
      expect(a.pospuestaHasta, DateTime(2026, 12, 20));
      expect(a.datos, <String, String>{'Nº orden': 'OR-2026-0001', 'Taller': '-'});
      expect(a.diasTexto, '25 d');
      expect(a.abierta, isTrue);
    });

    test('tolera joins vacíos (sin permiso para ver el gestor) y valores desconocidos', () {
      final AlertaMantenimientoEntity a = AlertaMantenimientoSupabaseModel.fromJson(<String, dynamic>{
        'id': 'id-2',
        'tipo': 'desconocido',
        'severidad': 'aviso',
        'estado': 'resuelta',
        'detalle': 'ITV vencida',
        'dias': -3,
        'es_plazo': true,
        'datos': null,
        'primera_deteccion': '2026-11-01T05:00:00+00:00',
        'tvehiculos': null,
        'gestor': null,
      }).toEntity();

      expect(a.tipo, TipoAlertaMantenimiento.itv);
      expect(a.vehiculoMatricula, isNull);
      expect(a.gestionadaPorNombre, isNull);
      expect(a.datos, isEmpty);
      expect(a.abierta, isFalse);
      expect(a.diasTexto, 'Vencida hace 3 d');
    });
  });
}
