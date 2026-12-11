import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/encuesta_satisfaccion_repository.dart';

/// Pass-through al datasource de encuestas de satisfacción del core
class EncuestaSatisfaccionRepositoryImpl implements EncuestaSatisfaccionRepository {
  EncuestaSatisfaccionRepositoryImpl() : _dataSource = EncuestasSatisfaccionDataSourceFactory.createSupabase();

  final EncuestasSatisfaccionDataSource _dataSource;

  @override
  Future<EncuestaSatisfaccionEntity?> getByTraslado(String trasladoId) => _dataSource.getByTraslado(trasladoId);

  @override
  Future<EncuestaSatisfaccionEntity> registrar(NuevaEncuestaSatisfaccion encuesta) {
    debugPrint('📋 [EncuestaSatisfaccionRepository] ${encuesta.trasladoId} (rechazada: ${encuesta.rechazada})');
    return _dataSource.registrar(encuesta);
  }
}
