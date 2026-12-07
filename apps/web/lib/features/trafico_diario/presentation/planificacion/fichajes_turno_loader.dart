import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Añade a los conductores de turno su fichaje real del día
///
/// Dos consultas para todos los conductores: fichajes (RPC `fn_fichajes_conductores`)
/// e inicios de turno de la app (`inicios_turno`: validación, vehículo real,
/// fin de turno).
class FichajesTurnoLoader {
  const FichajesTurnoLoader._();

  /// Se acepta una entrada hasta 4 h antes del inicio del turno
  static const Duration margenEntrada = Duration(hours: 4);

  static SupabaseClient get _db => Supabase.instance.client;

  static Future<List<RecursoTurno>> aplicar(List<RecursoTurno> recursos, DateTime dia) async {
    if (recursos.isEmpty) {
      return recursos;
    }
    try {
      final DateTime desde = dia.subtract(const Duration(hours: 12));
      final DateTime hasta = dia.add(const Duration(hours: 48));
      // RPC: la RLS de registros_horarios no deja leer a jefe_trafico/coordinador
      // y la función solo expone id, persona, tipo y hora (sin GPS)
      final List<dynamic> filas = await _db.rpc<List<dynamic>>(
        'fn_fichajes_conductores',
        params: <String, dynamic>{
          'p_personal_ids': recursos.map((RecursoTurno r) => r.idConductor).toList(),
          'p_desde': desde.toUtc().toIso8601String(),
          'p_hasta': hasta.toUtc().toIso8601String(),
        },
      );
      final List<Map<String, dynamic>> registros = filas.cast<Map<String, dynamic>>();

      final List<String> idsEntrada = <String>[
        for (final Map<String, dynamic> r in registros)
          if (r['tipo'] == 'entrada') r['id'] as String,
      ];
      final Map<String, Map<String, dynamic>> inicios = await _inicios(idsEntrada);

      return <RecursoTurno>[
        for (final RecursoTurno r in recursos)
          r.conFichaje(
            emparejar(
              recurso: r,
              dia: dia,
              registros: registros.where((Map<String, dynamic> x) => x['personal_id'] == r.idConductor).toList(),
              iniciosPorEntrada: inicios,
            ),
          ),
      ];
    } catch (e) {
      debugPrint('❌ RecursosTurno: no se pudieron cargar los fichajes: $e');
      return recursos;
    }
  }

  static Future<Map<String, Map<String, dynamic>>> _inicios(List<String> idsEntrada) async {
    if (idsEntrada.isEmpty) {
      return <String, Map<String, dynamic>>{};
    }
    final List<Map<String, dynamic>> rows = await _db
        .from('inicios_turno')
        .select('registro_entrada_id, estado_validacion, vehiculo_id, vehiculo_matricula, fin_turno_at')
        .inFilter('registro_entrada_id', idsEntrada);
    return <String, Map<String, dynamic>>{
      for (final Map<String, dynamic> r in rows) r['registro_entrada_id'] as String: r,
    };
  }

  /// Elige la entrada del turno (la última dentro de la ventana) y su salida
  ///
  /// [registros] del conductor, ordenados por `fecha_hora` ascendente.
  @visibleForTesting
  static FichajeTurno? emparejar({
    required RecursoTurno recurso,
    required DateTime dia,
    required List<Map<String, dynamic>> registros,
    required Map<String, Map<String, dynamic>> iniciosPorEntrada,
  }) {
    final DateTime desde = (recurso.inicio ?? dia).subtract(margenEntrada);
    final DateTime hasta = recurso.fin ?? dia.add(const Duration(days: 1));

    int? iEntrada;
    for (int i = 0; i < registros.length; i++) {
      final DateTime? h = _hora(registros[i]);
      if (registros[i]['tipo'] == 'entrada' && h != null && !h.isBefore(desde) && !h.isAfter(hasta)) {
        iEntrada = i;
      }
    }
    if (iEntrada == null) {
      return null;
    }
    final Map<String, dynamic> entrada = registros[iEntrada];
    DateTime? salida;
    for (final Map<String, dynamic> r in registros.skip(iEntrada + 1)) {
      if (r['tipo'] == 'entrada') {
        break;
      }
      if (r['tipo'] == 'salida') {
        salida = _hora(r);
        break;
      }
    }
    final Map<String, dynamic>? inicio = iniciosPorEntrada[entrada['id']];
    return FichajeTurno(
      entrada: _hora(entrada)!,
      salida: salida,
      finTurno: DateTime.tryParse(inicio?['fin_turno_at'] as String? ?? '')?.toLocal(),
      estadoValidacion: inicio?['estado_validacion'] as String?,
      idVehiculoReal: inicio?['vehiculo_id'] as String?,
      matriculaReal: inicio?['vehiculo_matricula'] as String?,
    );
  }

  static DateTime? _hora(Map<String, dynamic> r) => DateTime.tryParse(r['fecha_hora'] as String? ?? '')?.toLocal();
}
