import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/entities/cuadrante_filter.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/entities/personal_con_turnos_entity.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repositories/cuadrante_repository.dart';
import 'package:ambutrack_web/features/personal/data/services/tablas_maestras_service.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/entities/puesto_entity.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Implementación del repositorio de cuadrante
@LazySingleton(as: CuadranteRepository)
class CuadranteRepositoryImpl implements CuadranteRepository {
  CuadranteRepositoryImpl(this._supabase)
      : _turnosDataSource = TurnoDataSourceFactory.createSupabase(),
        _fichajesDataSource = RegistroHorarioDataSourceFactory.createSupabase();

  final SupabaseClient _supabase;
  final TurnoDataSource _turnosDataSource;
  final RegistroHorarioDataSource _fichajesDataSource;

  @override
  Future<List<PersonalConTurnosEntity>> getCuadrante(CuadranteFilter filter) async {
    try {
      debugPrint('🔍 CuadranteRepository: Obteniendo cuadrante con filtros...');
      debugPrint('   Categoría: ${filter.categoriaServicio?.name}');
      debugPrint('   Puesto: ${filter.puestoId}');
      debugPrint('   Rango: ${filter.fechaInicio} - ${filter.fechaFin}');

      // Construir query de personal con filtros
      PostgrestFilterBuilder<dynamic> query = _supabase
          .from('tpersonal')
          .select('*, tcategorias(categoria), tpuestos!puesto_trabajo_id(nombre)');

      // IMPORTANTE: Solo personal activo
      query = query.eq('activo', true);

      // Filtrar por puesto (si se proporciona)
      if (filter.puestoId != null) {
        query = query.eq('id_tpuesto', filter.puestoId!);
      }

      // Ejecutar query ordenado por apellidos
      final dynamic response = await query.order('apellidos');
      final List<dynamic> responseList = response as List<dynamic>;

      debugPrint('✅ Personal obtenido: ${responseList.length}');

      // Convertir a entidades extrayendo categoría y puesto de los JOIN
      final Map<String, String> puestos = <String, String>{};
      final List<PersonalEntity> personalList = responseList.cast<Map<String, dynamic>>().map((Map<String, dynamic> itemMap) {
        final dynamic categoriaData = itemMap['tcategorias'];
        String? categoriaNombre;
        if (categoriaData is Map && categoriaData.isNotEmpty) {
          categoriaNombre = categoriaData['categoria']?.toString();
        }
        final dynamic puestoData = itemMap['tpuestos'];
        if (puestoData is Map && puestoData['nombre'] != null) {
          puestos[itemMap['id'].toString()] = puestoData['nombre'].toString();
        }
        final Map<String, dynamic> itemWithCategoria = Map<String, dynamic>.from(itemMap)
          ..['categoria'] = categoriaNombre
          ..remove('tcategorias')
          ..remove('tpuestos');
        return PersonalEntity.fromMap(itemWithCategoria);
      }).toList();

      // Obtener turnos para el rango de fechas
      List<TurnoEntity> turnosList = <TurnoEntity>[];
      if (filter.fechaInicio != null && filter.fechaFin != null) {
        turnosList = await _turnosDataSource.getByDateRange(
          startDate: filter.fechaInicio!,
          endDate: filter.fechaFin!,
        );
      }

      debugPrint('✅ Turnos obtenidos: ${turnosList.length}');

      final List<RegistroHorarioEntity> fichajesList = await _getFichajes(filter);
      final Map<String, String> nombresPuesto = await _getNombresPuesto();

      // Combinar personal con sus turnos y fichajes
      final List<PersonalConTurnosEntity> cuadrante = personalList.map((PersonalEntity persona) {
        final List<TurnoEntity> turnosPersona = turnosList
            .where((TurnoEntity turno) => turno.idPersonal == persona.id)
            .toList();

        return PersonalConTurnosEntity(
          personal: persona,
          turnos: turnosPersona,
          fichajes: fichajesList.where((RegistroHorarioEntity f) => f.personalId == persona.id).toList(),
          puesto: puestos[persona.id],
          nombresPuesto: nombresPuesto,
        );
      }).toList();

      // Filtrar solo con turnos si está activado
      if (filter.soloConTurnos) {
        final List<PersonalConTurnosEntity> filtered =
            cuadrante.where((PersonalConTurnosEntity pc) => pc.turnos.isNotEmpty).toList();
        debugPrint('✅ Filtrado solo con turnos: ${filtered.length}/${cuadrante.length}');
        return filtered;
      }

      debugPrint('✅ Cuadrante generado: ${cuadrante.length} personas');
      return cuadrante;
    } catch (e, stackTrace) {
      debugPrint('❌ Error al obtener cuadrante: $e');
      debugPrint('❌ StackTrace: $stackTrace');
      rethrow;
    }
  }

  /// Catálogo de puestos (cacheado) para mostrar el puesto de cada turno
  Future<Map<String, String>> _getNombresPuesto() async {
    try {
      final List<PuestoEntity> puestos = await TablasMaestrasService().getPuestos();
      return <String, String>{for (final PuestoEntity p in puestos) p.id: p.nombre};
    } catch (e) {
      debugPrint('⚠️ CuadranteRepository: No se pudieron cargar puestos: $e');
      return <String, String>{};
    }
  }

  /// Fichajes del rango (+1 día por los turnos que cruzan medianoche).
  /// Si fallan no se bloquea el cuadrante: solo no se ve la jornada real.
  Future<List<RegistroHorarioEntity>> _getFichajes(CuadranteFilter filter) async {
    if (filter.fechaInicio == null || filter.fechaFin == null) {
      return <RegistroHorarioEntity>[];
    }
    try {
      final List<RegistroHorarioEntity> fichajes = await _fichajesDataSource.getByDateRange(
        filter.fechaInicio!.subtract(const Duration(days: 1)),
        filter.fechaFin!.add(const Duration(days: 1)),
      );
      debugPrint('✅ Fichajes obtenidos: ${fichajes.length}');
      return fichajes;
    } catch (e) {
      debugPrint('⚠️ CuadranteRepository: No se pudieron cargar fichajes: $e');
      return <RegistroHorarioEntity>[];
    }
  }

  @override
  Future<List<PersonalConTurnosEntity>> getCuadranteSemanal({
    required DateTime primerDiaSemana,
    CuadranteFilter? filter,
  }) async {
    debugPrint('📅 CuadranteRepository: Obteniendo cuadrante semanal');
    debugPrint('   Semana iniciando: ${primerDiaSemana.toIso8601String()}');

    // Normalizar fechas a medianoche
    final DateTime inicioNormalizado = DateTime(
      primerDiaSemana.year,
      primerDiaSemana.month,
      primerDiaSemana.day,
    );

    // Calcular último día de la semana (domingo) a las 23:59:59
    final DateTime finNormalizado = DateTime(
      inicioNormalizado.year,
      inicioNormalizado.month,
      inicioNormalizado.day + 6,
      23,
      59,
      59,
    );

    debugPrint('   Rango normalizado: ${inicioNormalizado.toIso8601String()} → ${finNormalizado.toIso8601String()}');

    // Crear filtro con rango de fechas
    final CuadranteFilter filterConFechas = (filter ?? const CuadranteFilter()).copyWith(
      fechaInicio: inicioNormalizado,
      fechaFin: finNormalizado,
    );

    return getCuadrante(filterConFechas);
  }

  @override
  Future<List<PersonalConTurnosEntity>> getCuadranteMensual({
    required int mes,
    required int anio,
    CuadranteFilter? filter,
  }) async {
    debugPrint('📅 CuadranteRepository: Obteniendo cuadrante mensual');
    debugPrint('   Mes/Año: $mes/$anio');

    // Calcular primer día del mes a las 00:00:00
    final DateTime primerDia = DateTime(anio, mes);

    // Calcular último día del mes a las 23:59:59
    final DateTime ultimoDiaMes = DateTime(anio, mes + 1, 0); // Día 0 del siguiente mes = último día del mes actual
    final DateTime ultimoDia = DateTime(
      ultimoDiaMes.year,
      ultimoDiaMes.month,
      ultimoDiaMes.day,
      23,
      59,
      59,
    );

    debugPrint('   Rango normalizado: ${primerDia.toIso8601String()} → ${ultimoDia.toIso8601String()}');

    // Crear filtro con rango de fechas
    final CuadranteFilter filterConFechas = (filter ?? const CuadranteFilter()).copyWith(
      fechaInicio: primerDia,
      fechaFin: ultimoDia,
    );

    return getCuadrante(filterConFechas);
  }
}
