import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/vehiculos/its/domain/repositories/its_repository.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_presentacion.dart';
import 'package:material_ui/material_ui.dart';

/// Comprobación de la ITS antes de asignar un vehículo (tráfico y cuadrante).
///
/// Un vehículo con la ITS caducada o desfavorable no se puede asignar: la BD lo
/// impide con un trigger salvo para administración. Aquí se avisa antes de
/// intentarlo y, si el usuario es admin, se pide confirmación para forzarlo.
class ItsAsignacionGuard {
  const ItsAsignacionGuard._();

  /// Texto del error que lanza el trigger de la BD
  static const String _marcaErrorTrigger = 'ITS caducada o desfavorable';

  /// Texto que se muestra junto a los vehículos bloqueados
  static const String etiquetaNoAsignable = 'No asignable (ITS)';

  static const Duration _vigenciaCache = Duration(minutes: 2);
  static List<ItsEstadoVehiculoEntity>? _cache;
  static DateTime? _cacheEn;

  /// Olvida la caché (tras registrar o borrar una ITS)
  static void invalidar() => _cache = null;

  /// Estado ITS de la flota (cacheado unos minutos; vacío si no se puede consultar)
  static Future<List<ItsEstadoVehiculoEntity>> _flota() async {
    final DateTime ahora = DateTime.now();
    final List<ItsEstadoVehiculoEntity>? cache = _cache;
    final DateTime? cacheEn = _cacheEn;
    if (cache != null && cacheEn != null && ahora.difference(cacheEn) < _vigenciaCache) {
      return cache;
    }
    try {
      final List<ItsEstadoVehiculoEntity> flota = await getIt<ItsRepository>().getEstadoFlota();
      _cache = flota;
      _cacheEn = ahora;
      return flota;
    } catch (e) {
      // Si no se puede consultar, no se bloquea en la interfaz: la BD sigue protegiendo
      debugPrint('⚠️ ItsAsignacionGuard: no se pudo consultar la ITS de la flota: $e');
      return const <ItsEstadoVehiculoEntity>[];
    }
  }

  /// Ids de los vehículos que no se pueden asignar en alguna de [fechas]
  /// (hoy si no se indica ninguna). Misma regla que el trigger de la BD.
  static Future<Set<String>> vehiculosBloqueados({Iterable<DateTime?> fechas = const <DateTime?>[]}) async {
    final List<ItsEstadoVehiculoEntity> flota = await _flota();
    final List<DateTime> dias = <DateTime>[for (final DateTime? f in fechas) ?f];
    if (dias.isEmpty) {
      dias.add(DateTime.now());
    }
    return <String>{
      for (final ItsEstadoVehiculoEntity e in flota)
        if (dias.any(e.bloqueaEn)) e.vehiculoId,
    };
  }

  /// true si [error] es el rechazo del trigger de ITS
  static bool esErrorIts(Object? error) => error.toString().contains(_marcaErrorTrigger);

  /// Comprueba la ITS de [vehiculoId] para [fechas] (hoy si no se indican).
  /// Devuelve true si se puede seguir con la asignación.
  ///
  /// - Sin bloqueo: true.
  /// - Bloqueado y no admin: aviso de error y false.
  /// - Bloqueado y admin: confirmación para forzar.
  static Future<bool> permitirAsignar(
    BuildContext context, {
    required String vehiculoId,
    required String matricula,
    Iterable<DateTime?> fechas = const <DateTime?>[],
  }) async {
    final Set<String> bloqueados = await vehiculosBloqueados(fechas: fechas);
    if (!context.mounted) {
      return false;
    }
    if (!bloqueados.contains(vehiculoId)) {
      return true;
    }
    if (!ItsPresentacion.esAdmin()) {
      await mostrarNoAsignable(context, matricula: matricula);
      return false;
    }
    return confirmarForzado(context, matricula: matricula);
  }

  /// Confirmación de administración para asignar un vehículo con la ITS bloqueante
  static Future<bool> confirmarForzado(BuildContext context, {required String matricula}) async {
    final bool? ok = await showSimpleConfirmationDialog(
      context: context,
      title: 'Forzar asignación',
      message: 'El vehículo $matricula tiene la ITS caducada o desfavorable. '
          'Como administrador puedes asignarlo igualmente y quedará registrado. ¿Quieres continuar?',
      confirmText: 'Asignar igualmente',
      icon: Icons.health_and_safety_outlined,
      iconColor: AppColors.warning,
      confirmButtonColor: AppColors.warning,
    );
    return ok ?? false;
  }

  /// Aviso de que el vehículo no se puede asignar por la ITS
  static Future<void> mostrarNoAsignable(BuildContext context, {required String matricula}) {
    return showResultDialog(
      context: context,
      title: 'Vehículo no asignable (ITS)',
      message: 'El vehículo $matricula tiene la ITS caducada o desfavorable y no se puede asignar. '
          'Solo administración puede forzarlo.',
      type: ResultType.error,
    );
  }

  /// Error del trigger de ITS al guardar (mensaje de la BD)
  static Future<void> mostrarErrorIts(BuildContext context, Object error) {
    return showResultDialog(
      context: context,
      title: 'Vehículo no asignable (ITS)',
      message: 'No se ha podido guardar la asignación porque el vehículo tiene la ITS caducada o desfavorable.',
      details: error.toString(),
      type: ResultType.error,
    );
  }
}
