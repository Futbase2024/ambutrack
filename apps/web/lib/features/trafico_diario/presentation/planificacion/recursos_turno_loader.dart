import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/fichajes_turno_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Carga los conductores con turno (y vehículo) de un día.
///
/// Antes se pedía la matrícula de cada vehículo por separado; ahora se piden
/// todos los vehículos en una sola consulta, junto con lo que admiten
/// (camilla, silla eléctrica) para avisar de incompatibilidades.
class RecursosTurnoLoader {
  const RecursosTurnoLoader._();

  static SupabaseClient get _db => Supabase.instance.client;

  static Future<List<RecursoTurno>> cargar(DateTime dia) async {
    final DateTime inicioDia = DateTime(dia.year, dia.month, dia.day);
    final DateTime finDia = DateTime(dia.year, dia.month, dia.day, 23, 59, 59);
    try {
      final List<Map<String, dynamic>> turnos = await _db
          .from('turnos')
          .select('idPersonal, nombrePersonal, idVehiculo, fechaInicio, fechaFin, horaInicio, horaFin')
          .eq('activo', true)
          .not('idVehiculo', 'is', null)
          .lte('fechaInicio', finDia.toIso8601String())
          .gte('fechaFin', inicioDia.toIso8601String())
          .order('horaInicio');

      final Set<String> idsVehiculo = <String>{for (final Map<String, dynamic> t in turnos) t['idVehiculo'] as String};
      final Map<String, Map<String, dynamic>> vehiculos = await _vehiculos(idsVehiculo);

      final Map<String, RecursoTurno> porConductor = <String, RecursoTurno>{};
      for (final Map<String, dynamic> t in turnos) {
        final String idConductor = t['idPersonal'] as String;
        if (porConductor.containsKey(idConductor)) {
          continue;
        }
        final String idVehiculo = t['idVehiculo'] as String;
        final Map<String, dynamic>? v = vehiculos[idVehiculo];
        final (DateTime?, DateTime?) horario = _horario(inicioDia, t);
        porConductor[idConductor] = RecursoTurno(
          idConductor: idConductor,
          nombreConductor: (t['nombrePersonal'] as String? ?? '').toUpperCase(),
          idVehiculo: idVehiculo,
          matricula: (v?['matricula'] as String?) ?? 'Sin matrícula',
          inicio: horario.$1,
          fin: horario.$2,
          capacidadCamilla: (v?['capacidad_camilla'] as num?)?.toInt(),
          capacidadPasajeros: (v?['capacidad_pasajeros'] as num?)?.toInt(),
          tieneSillaElectrica: v?['tiene_silla_electrica'] as bool?,
        );
      }
      debugPrint('✅ RecursosTurno: ${porConductor.length} conductores con turno el ${inicioDia.toIso8601String()}');
      return await FichajesTurnoLoader.aplicar(porConductor.values.toList(), inicioDia);
    } catch (e) {
      debugPrint('❌ RecursosTurno: error cargando conductores con turno: $e');
      return <RecursoTurno>[];
    }
  }

  static Future<Map<String, Map<String, dynamic>>> _vehiculos(Set<String> ids) async {
    if (ids.isEmpty) {
      return <String, Map<String, dynamic>>{};
    }
    final List<Map<String, dynamic>> rows = await _db
        .from('tvehiculos')
        .select('id, matricula, capacidad_camilla, capacidad_pasajeros, tiene_silla_electrica')
        .inFilter('id', ids.toList());
    return <String, Map<String, dynamic>>{for (final Map<String, dynamic> r in rows) r['id'] as String: r};
  }

  /// Inicio y fin del turno en el día (los turnos de noche acaban al día siguiente)
  static (DateTime?, DateTime?) _horario(DateTime dia, Map<String, dynamic> t) {
    final DateTime? inicio =
        _enDia(dia, t['horaInicio'] as String?) ?? DateTime.tryParse(t['fechaInicio'] as String? ?? '')?.toLocal();
    DateTime? fin =
        _enDia(dia, t['horaFin'] as String?) ?? DateTime.tryParse(t['fechaFin'] as String? ?? '')?.toLocal();
    if (inicio != null && fin != null && !fin.isAfter(inicio)) {
      fin = fin.add(const Duration(days: 1));
    }
    return (inicio, fin);
  }

  static DateTime? _enDia(DateTime dia, String? hhmm) {
    final List<String> partes = (hhmm ?? '').split(':');
    if (partes.length < 2) {
      return null;
    }
    final int? h = int.tryParse(partes[0]);
    final int? m = int.tryParse(partes[1]);
    if (h == null || m == null) {
      return null;
    }
    return DateTime(dia.year, dia.month, dia.day, h, m);
  }
}
