import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/preferencias_rejilla/preferencias_rejilla_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Pass-through al datasource de Supabase
@LazySingleton(as: PreferenciasRejillaRepository)
class PreferenciasRejillaRepositoryImpl implements PreferenciasRejillaRepository {
  PreferenciasRejillaRepositoryImpl() : _dataSource = PreferenciasRejillaDataSourceFactory.createSupabase();

  final PreferenciasRejillaDataSource _dataSource;

  @override
  Future<PreferenciaRejillaEntity?> get(String gridKey) async {
    debugPrint('📦 PreferenciasRejilla: cargando "$gridKey"');
    return _dataSource.get(gridKey);
  }

  @override
  Future<void> save(PreferenciaRejillaEntity preferencia) => _dataSource.save(preferencia);

  @override
  Future<void> delete(String gridKey) => _dataSource.delete(gridKey);
}
