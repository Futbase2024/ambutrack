import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/personal_repository.dart';
import 'package:ambutrack_web/features/tablas/centros_hospitalarios/domain/repositories/centro_hospitalario_repository.dart';
import 'package:ambutrack_web/features/tablas/localidades/domain/repositories/localidad_repository.dart';
import 'package:flutter/foundation.dart';

/// Nombres que necesita la rejilla de planificación (localidades, personal
/// y hospitales), cargados una vez con sus repositorios
class PlanificarDatosAuxiliares {
  final Map<String, String> localidadesPorId = <String, String>{};
  final Map<String, String> personalPorId = <String, String>{};
  final Map<String, String> hospitalesPorId = <String, String>{};
  final Map<String, String> localidadesPorNombreHospital = <String, String>{};

  Future<void> cargar() async {
    await Future.wait<void>(<Future<void>>[_localidades(), _personal(), _hospitales()]);
  }

  Future<void> _localidades() async {
    try {
      final List<LocalidadEntity> lista = await getIt<LocalidadRepository>().getAll();
      for (final LocalidadEntity l in lista) {
        localidadesPorId[l.id] = l.nombre;
      }
      debugPrint('✅ Cargadas ${localidadesPorId.length} localidades');
    } catch (e) {
      debugPrint('⚠️ Error cargando localidades: $e');
    }
  }

  Future<void> _personal() async {
    try {
      final List<PersonalEntity> lista = await getIt<PersonalRepository>().getAll();
      for (final PersonalEntity p in lista) {
        personalPorId[p.id] = p.nombreCompleto;
      }
      debugPrint('✅ Cargado ${personalPorId.length} registros de personal');
    } catch (e) {
      debugPrint('⚠️ Error cargando personal: $e');
    }
  }

  Future<void> _hospitales() async {
    try {
      final List<CentroHospitalarioEntity> lista = await getIt<CentroHospitalarioRepository>().getAll();
      for (final CentroHospitalarioEntity h in lista) {
        hospitalesPorId[h.id] = h.nombre;
        final String? localidad = h.localidadNombre;
        if (localidad != null && localidad.isNotEmpty) {
          localidadesPorNombreHospital[h.nombre] = localidad;
        }
      }
      debugPrint('✅ Cargados ${hospitalesPorId.length} hospitales');
    } catch (e) {
      debugPrint('⚠️ Error cargando hospitales: $e');
    }
  }
}
