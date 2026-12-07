import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/geolocalizacion/domain/repositories/geolocalizacion_repository.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/alerta_mantenimiento_repository.dart';
import 'package:ambutrack_web/features/trafico_diario/data/repositories/incidencias_servicio_repository_impl.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Datos de contacto del conductor (`tpersonal`)
class ContactoConductor {
  const ContactoConductor({this.telefono, this.movil, this.email, this.dni, this.categoria, this.usuarioId});

  final String? telefono;
  final String? movil;
  final String? email;
  final String? dni;
  final String? categoria;

  /// Usuario de la app (null = no puede recibir notificaciones)
  final String? usuarioId;

  /// Teléfono preferente: móvil y, si no hay, fijo
  String? get telefonoPreferente {
    final String? m = movil?.trim();
    return m != null && m.isNotEmpty ? m : telefono?.trim();
  }
}

/// Lo que no viene con la planificación y se consulta al abrir la jornada
class JornadaExtras {
  const JornadaExtras({
    this.contacto,
    this.checklistHoy,
    this.checklistConsultado = false,
    this.alertasVehiculo = const <AlertaMantenimientoEntity>[],
    this.ultimaUbicacion,
    this.recorrido = const <UbicacionVehiculoEntity>[],
    this.incidencias = const <IncidenciaTrasladoEntity>[],
  });

  final ContactoConductor? contacto;

  /// Hora del checklist pre-servicio de hoy (null = no hecho o no consultado)
  final DateTime? checklistHoy;

  /// Se pudo consultar el checklist (si no, no se avisa)
  final bool checklistConsultado;

  /// Alertas de mantenimiento sin resolver del vehículo (ITV, seguro, taller…)
  final List<AlertaMantenimientoEntity> alertasVehiculo;

  /// Última posición GPS del vehículo
  final UbicacionVehiculoEntity? ultimaUbicacion;

  /// Posiciones GPS desde el inicio del turno (recorrido real)
  final List<UbicacionVehiculoEntity> recorrido;

  /// Incidencias de servicio reportadas ese día (de todos los traslados;
  /// se filtran por los del conductor al pintarlas)
  final List<IncidenciaTrasladoEntity> incidencias;
}

/// Carga en paralelo los datos extra de la jornada de un conductor.
/// Cada consulta falla por separado: si una no está disponible, el resto se muestra.
class JornadaConductorLoader {
  const JornadaConductorLoader._();

  static SupabaseClient get _db => Supabase.instance.client;

  /// Vehículo con el que trabaja de verdad (el del fichaje si ha cambiado)
  static String vehiculoReal(RecursoTurno r) => r.fichaje?.idVehiculoReal ?? r.idVehiculo;

  static Future<JornadaExtras> cargar(RecursoTurno recurso, DateTime dia) async {
    final String idVehiculo = vehiculoReal(recurso);
    final DateTime inicioDia = DateTime(dia.year, dia.month, dia.day);
    final DateTime desdeGps = recurso.inicio ?? inicioDia;

    final Future<ContactoConductor?> contacto = _contacto(recurso.idConductor);
    final Future<(DateTime?, bool)> checklist = _checklist(idVehiculo, inicioDia);
    final Future<List<AlertaMantenimientoEntity>> alertas = _alertas(idVehiculo);
    final Future<UbicacionVehiculoEntity?> ultima = _ultimaUbicacion(idVehiculo);
    final Future<List<UbicacionVehiculoEntity>> recorrido = _recorrido(idVehiculo, desdeGps);
    final Future<List<IncidenciaTrasladoEntity>> incidencias = _incidencias(inicioDia);

    final (DateTime?, bool) c = await checklist;
    return JornadaExtras(
      contacto: await contacto,
      checklistHoy: c.$1,
      checklistConsultado: c.$2,
      alertasVehiculo: await alertas,
      ultimaUbicacion: await ultima,
      recorrido: await recorrido,
      incidencias: await incidencias,
    );
  }

  static Future<ContactoConductor?> _contacto(String idPersonal) async {
    try {
      final Map<String, dynamic>? r = await _db
          .from('tpersonal')
          .select('telefono, movil, email, dni, categoria, usuario_id')
          .eq('id', idPersonal)
          .maybeSingle();
      if (r == null) {
        return null;
      }
      return ContactoConductor(
        telefono: r['telefono'] as String?,
        movil: r['movil'] as String?,
        email: r['email'] as String?,
        dni: r['dni'] as String?,
        categoria: r['categoria'] as String?,
        usuarioId: r['usuario_id'] as String?,
      );
    } catch (e) {
      debugPrint('❌ Jornada: error cargando contacto del conductor: $e');
      return null;
    }
  }

  static Future<(DateTime?, bool)> _checklist(String idVehiculo, DateTime inicioDia) async {
    try {
      final List<Map<String, dynamic>> rows = await _db
          .from('checklists_vehiculo')
          .select('fecha_realizacion')
          .eq('vehiculo_id', idVehiculo)
          .eq('tipo', TipoChecklist.preServicio.toJson())
          .gte('fecha_realizacion', inicioDia.toUtc().toIso8601String())
          .lt('fecha_realizacion', inicioDia.add(const Duration(days: 1)).toUtc().toIso8601String())
          .order('fecha_realizacion', ascending: false)
          .limit(1);
      final DateTime? hora = rows.isEmpty
          ? null
          : DateTime.tryParse(rows.first['fecha_realizacion'] as String? ?? '')?.toLocal();
      return (hora, true);
    } catch (e) {
      debugPrint('❌ Jornada: error consultando checklist del vehículo: $e');
      return (null, false);
    }
  }

  static Future<List<AlertaMantenimientoEntity>> _alertas(String idVehiculo) async {
    try {
      final List<AlertaMantenimientoEntity> todas = await getIt<AlertaMantenimientoRepository>().getAll();
      return todas
          .where(
            (AlertaMantenimientoEntity a) =>
                a.vehiculoId == idVehiculo &&
                a.estado != EstadoAlertaMantenimiento.resuelta &&
                a.estado != EstadoAlertaMantenimiento.pospuesta,
          )
          .toList()
        ..sort((AlertaMantenimientoEntity a, AlertaMantenimientoEntity b) => a.severidad.index - b.severidad.index);
    } catch (e) {
      debugPrint('❌ Jornada: error cargando alertas de mantenimiento: $e');
      return <AlertaMantenimientoEntity>[];
    }
  }

  static Future<UbicacionVehiculoEntity?> _ultimaUbicacion(String idVehiculo) async {
    try {
      final List<UbicacionVehiculoEntity> ultimas = await getIt<GeolocalizacionRepository>().getUltimas();
      return ultimas.where((UbicacionVehiculoEntity u) => u.vehiculoId == idVehiculo).firstOrNull;
    } catch (e) {
      debugPrint('❌ Jornada: error cargando la última posición GPS: $e');
      return null;
    }
  }

  static Future<List<UbicacionVehiculoEntity>> _recorrido(String idVehiculo, DateTime desde) async {
    try {
      return await getIt<GeolocalizacionRepository>().getRecorrido(idVehiculo, desde: desde);
    } catch (e) {
      debugPrint('❌ Jornada: error cargando el recorrido GPS: $e');
      return <UbicacionVehiculoEntity>[];
    }
  }

  static Future<List<IncidenciaTrasladoEntity>> _incidencias(DateTime inicioDia) async {
    try {
      return await IncidenciasServicioRepositoryImpl().getByRangoFechas(
        desde: inicioDia,
        hasta: inicioDia.add(const Duration(days: 1)),
      );
    } catch (e) {
      debugPrint('❌ Jornada: error cargando incidencias de servicio: $e');
      return <IncidenciaTrasladoEntity>[];
    }
  }
}
