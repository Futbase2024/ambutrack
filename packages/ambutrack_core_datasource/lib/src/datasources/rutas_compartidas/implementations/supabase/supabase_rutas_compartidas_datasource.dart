import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/orden_ruta_traslado_entity.dart';
import '../../rutas_compartidas_contract.dart';

/// Implementación Supabase de [RutasCompartidasDataSource] (RPC `fn_guardar_ruta_compartida`)
class SupabaseRutasCompartidasDataSource implements RutasCompartidasDataSource {
  SupabaseRutasCompartidasDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  @override
  Future<void> guardar(List<OrdenRutaTrasladoEntity> paradas, {List<String> quitar = const <String>[]}) async {
    debugPrint('🧭 RutasCompartidas: guardando orden de ${paradas.length} traslados');
    await _supabase.rpc<dynamic>(
      'fn_guardar_ruta_compartida',
      params: <String, dynamic>{
        'p_paradas': <Map<String, dynamic>>[
          for (final OrdenRutaTrasladoEntity p in paradas)
            <String, dynamic>{
              'id': p.trasladoId,
              'recogida': p.ordenRecogida,
              'entrega': p.ordenEntrega,
              if (p.horaRecogida case final DateTime h)
                'hora': '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}',
            },
        ],
        'p_quitar': quitar,
      },
    );
  }
}
