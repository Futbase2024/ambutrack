import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Personal seleccionable en Rutas de Técnicos: técnicos y conductores.
///
/// En `tpersonal` la categoría y el usuario suelen estar vacíos, así que se
/// identifica a quien conduce por tener algún turno activo con vehículo
/// asignado (el mismo criterio que el panel de conductores de turno).
class TecnicosRutasLoader {
  const TecnicosRutasLoader._();

  static Future<List<TPersonalEntity>> cargar(TPersonalDataSource personal) async {
    final List<TPersonalEntity> activos = await personal.getActivos();
    final Set<String> conVehiculo = await _idsConTurnoConVehiculo();
    return filtrar(activos, conVehiculo);
  }

  /// Se queda con el personal que conduce. Si no hay ningún turno con vehículo
  /// (base de datos recién creada), devuelve todo el personal activo para no
  /// dejar la pantalla inutilizable.
  @visibleForTesting
  static List<TPersonalEntity> filtrar(List<TPersonalEntity> activos, Set<String> conVehiculo) {
    if (conVehiculo.isEmpty) {
      debugPrint('⚠️ TecnicosRutas: sin turnos con vehículo, se muestra todo el personal activo');
      return activos;
    }
    final List<TPersonalEntity> tecnicos =
        activos.where((TPersonalEntity p) => conVehiculo.contains(p.id)).toList();
    debugPrint('✅ TecnicosRutas: ${tecnicos.length} de ${activos.length} con turno y vehículo');
    return tecnicos;
  }

  static Future<Set<String>> _idsConTurnoConVehiculo() async {
    final List<Map<String, dynamic>> filas = await Supabase.instance.client
        .from('turnos')
        .select('idPersonal')
        .eq('activo', true)
        .not('idVehiculo', 'is', null);
    return <String>{
      for (final Map<String, dynamic> f in filas)
        if (f['idPersonal'] is String) f['idPersonal'] as String,
    };
  }
}
