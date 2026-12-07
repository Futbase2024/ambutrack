import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Envía un mensaje al móvil del conductor.
///
/// Usa la RPC `fn_notificar_conductor` (solo roles de coordinación); el
/// trigger `trg_encolar_push_notificacion` de `tnotificaciones` manda el push.
abstract final class NotificarConductor {
  /// [prioridad]: 'normal', 'importante' o 'urgente' (el móvil cambia icono y color)
  static Future<void> enviar({
    required String idPersonal,
    required String titulo,
    required String mensaje,
    String prioridad = 'normal',
  }) async {
    debugPrint('📨 Notificando al conductor $idPersonal');
    await Supabase.instance.client.rpc<dynamic>(
      'fn_notificar_conductor',
      params: <String, dynamic>{
        'p_personal_id': idPersonal,
        'p_titulo': titulo,
        'p_mensaje': mensaje,
        'p_prioridad': prioridad,
      },
    );
  }
}
