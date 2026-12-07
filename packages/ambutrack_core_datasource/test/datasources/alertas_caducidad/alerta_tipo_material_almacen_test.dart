import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la fila material_almacen de la vista se lee como AlertaTipo.materialAlmacen', () {
    final AlertaCaducidadEntity a = AlertaCaducidadSupabaseModel.fromJson(<String, dynamic>{
      'tipo_alerta': 'material_almacen',
      'entidad_id': 'alm-1',
      'entidad_key': 'ALMACEN:alm-1',
      'entidad_nombre': 'Base Central - Material: ADIRO 100 mg',
      'fecha_caducidad': '2026-06-26',
      'dias_restantes': -161,
      'severidad': 'critica',
      'tabla_origen': 'stock',
      'es_critica': true,
      'prioridad': 1,
    }).toEntity();

    expect(a.tipo, AlertaTipo.materialAlmacen);
    expect(a.entidadId, 'alm-1');
    expect(a.diasRestantes, -161);
  });
}
