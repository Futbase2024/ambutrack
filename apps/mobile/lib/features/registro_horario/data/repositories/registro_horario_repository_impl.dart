import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/services/sincronizacion_offline_service.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/registro_horario_repository.dart';
import 'fichajes_offline.dart';

/// Implementación del RegistroHorarioRepository
///
/// Sin conexión, los fichajes se guardan en la cola offline (con su id y su
/// hora real) y las lecturas combinan la copia local con lo pendiente de enviar.
class RegistroHorarioRepositoryImpl implements RegistroHorarioRepository {
  RegistroHorarioRepositoryImpl({SincronizacionOfflineService? offline, RegistroHorarioDataSource? dataSource})
      : _dataSource = dataSource ?? RegistroHorarioDataSourceFactory.createSupabase(),
        _offline = offline {
    _fichajes = FichajesOffline(_dataSource);
    _offline?.registrar(_fichajes);
  }

  final RegistroHorarioDataSource _dataSource;
  final SincronizacionOfflineService? _offline;
  late final FichajesOffline _fichajes;

  @override
  Future<RegistroHorarioEntity> crear(RegistroHorarioEntity registro) async {
    debugPrint('📦 [RegistroHorarioRepository] Creando fichaje: ${registro.tipo}');
    final SincronizacionOfflineService? offline = _offline;
    if (offline == null) {
      return _fichajes.registrarOnline(registro);
    }
    RegistroHorarioEntity? creado;
    await offline.enviarOEncolar(
      tipo: FichajesOffline.tipoOperacion,
      clave: registro.personalId,
      payload: registro.toJson(),
      creadaEn: registro.fechaHora,
      enviar: () async => creado = await _fichajes.registrarOnline(registro),
    );
    return creado ?? registro;
  }

  @override
  int pendientesDeEnvio(String personalId) =>
      _offline?.pendientesDe(FichajesOffline.tipoOperacion, clave: personalId) ?? 0;

  @override
  Future<List<RegistroHorarioEntity>> obtenerPorPersonal(
    String personalId, {
    int limit = 10,
  }) async {
    debugPrint('📦 [RegistroHorarioRepository] Obteniendo registros de: $personalId');
    final List<RegistroHorarioEntity> base = await _remotoOCopia(personalId);
    return _conPendientes(personalId, base).take(limit).toList();
  }

  @override
  Future<RegistroHorarioEntity?> obtenerUltimo(String personalId) async {
    debugPrint('📦 [RegistroHorarioRepository] Obteniendo último registro');
    final List<RegistroHorarioEntity> pendientes = _pendientes(personalId);
    try {
      final RegistroHorarioEntity? remoto = await _dataSource.getUltimoRegistro(personalId);
      return FichajesOffline.combinar(<RegistroHorarioEntity>[?remoto], pendientes).firstOrNull;
    } catch (e) {
      if (!ErrorMapper.esErrorDeRed(e)) {
        rethrow;
      }
      debugPrint('📴 [RegistroHorarioRepository] Sin red: último fichaje desde la copia local');
      return FichajesOffline.combinar(await _fichajes.leerCopia(personalId), pendientes).firstOrNull;
    }
  }

  @override
  Future<List<RegistroHorarioEntity>> obtenerPorRangoFechas(
    String personalId,
    DateTime inicio,
    DateTime fin,
  ) async {
    debugPrint('📦 [RegistroHorarioRepository] Obteniendo registros por rango');
    List<RegistroHorarioEntity> base;
    try {
      base = await _dataSource.getByPersonalIdAndDateRange(personalId, inicio, fin);
    } catch (e) {
      if (!ErrorMapper.esErrorDeRed(e)) {
        rethrow;
      }
      debugPrint('📴 [RegistroHorarioRepository] Sin red: rango desde la copia local');
      base = await _fichajes.leerCopia(personalId);
    }
    return _conPendientes(personalId, base)
        .where((RegistroHorarioEntity r) => !r.fechaHora.isBefore(inicio) && !r.fechaHora.isAfter(fin))
        .toList();
  }

  @override
  Future<List<RegistroHorarioEntity>> obtenerTodos(String personalId) async {
    debugPrint('📦 [RegistroHorarioRepository] Obteniendo TODOS los registros');
    return _conPendientes(personalId, await _remotoOCopia(personalId));
  }

  /// Lista del servidor (y la guarda como copia local); sin red, la copia local
  Future<List<RegistroHorarioEntity>> _remotoOCopia(String personalId) async {
    try {
      final List<RegistroHorarioEntity> remotos = await _dataSource.getByPersonalId(personalId);
      await _fichajes.guardarCopia(personalId, remotos);
      return remotos;
    } catch (e) {
      if (!ErrorMapper.esErrorDeRed(e)) {
        rethrow;
      }
      debugPrint('📴 [RegistroHorarioRepository] Sin red: fichajes desde la copia local');
      return _fichajes.leerCopia(personalId);
    }
  }

  List<RegistroHorarioEntity> _pendientes(String personalId) {
    final SincronizacionOfflineService? offline = _offline;
    return offline == null ? const <RegistroHorarioEntity>[] : FichajesOffline.pendientes(offline, personalId);
  }

  List<RegistroHorarioEntity> _conPendientes(String personalId, List<RegistroHorarioEntity> base) =>
      FichajesOffline.combinar(base, _pendientes(personalId));
}
