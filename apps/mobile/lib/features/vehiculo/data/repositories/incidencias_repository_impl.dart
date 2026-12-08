import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/services/sincronizacion_offline_service.dart';
import '../../domain/repositories/incidencias_repository.dart';

/// Implementación del repositorio de incidencias del vehículo.
///
/// Sin conexión, la incidencia se guarda en la cola offline (con su id) y se
/// envía al recuperar la cobertura.
@LazySingleton(as: IncidenciasRepository)
class IncidenciasRepositoryImpl implements IncidenciasRepository, ProcesadorOffline {
  IncidenciasRepositoryImpl({SincronizacionOfflineService? offline})
      : _dataSource = IncidenciaVehiculoDataSourceFactory.createSupabase(),
        _vehiculosDataSource = VehiculoDataSourceFactory.createSupabase(),
        _offline = offline {
    _offline?.registrar(this);
  }

  static const String tipoOperacion = 'incidencia_vehiculo';

  final IncidenciaVehiculoDataSource _dataSource;
  final VehiculoDataSource _vehiculosDataSource;
  final SincronizacionOfflineService? _offline;

  @override
  String get tipo => tipoOperacion;

  @override
  int get pendientesDeEnvio => _offline?.pendientesDe(tipoOperacion) ?? 0;

  /// Reenvío desde la cola. Si el kilometraje ya no es válido (otro lo subió
  /// mientras tanto), se guarda la incidencia sin tocar el del vehículo.
  @override
  Future<void> enviar(Map<String, dynamic> payload) async {
    final IncidenciaVehiculoEntity incidencia = IncidenciaVehiculoSupabaseModel.fromJson(payload).toEntity();
    try {
      await _crearOnline(incidencia);
    } on ArgumentError catch (e) {
      debugPrint('⚠️ IncidenciasRepository: kilometraje no aplicable al reenviar ($e)');
      await _dataSource.create(incidencia);
    }
  }

  @override
  Future<List<IncidenciaVehiculoEntity>> getAll() async {
    debugPrint('📦 IncidenciasRepository: Solicitando todas las incidencias...');
    return await _dataSource.getAll();
  }

  @override
  Future<IncidenciaVehiculoEntity> getById(String id) async {
    debugPrint('📦 IncidenciasRepository: Solicitando incidencia ID: $id');
    return await _dataSource.getById(id);
  }

  @override
  Future<List<IncidenciaVehiculoEntity>> getByVehiculoId(
      String vehiculoId) async {
    debugPrint(
        '📦 IncidenciasRepository: Solicitando incidencias del vehículo: $vehiculoId');
    return await _dataSource.getByVehiculoId(vehiculoId);
  }

  @override
  Future<List<IncidenciaVehiculoEntity>> getByEstado(
      EstadoIncidencia estado) async {
    debugPrint(
        '📦 IncidenciasRepository: Solicitando incidencias con estado: ${estado.name}');
    return await _dataSource.getByEstado(estado);
  }

  @override
  Future<IncidenciaVehiculoEntity> create(IncidenciaVehiculoEntity incidencia) async {
    final SincronizacionOfflineService? offline = _offline;
    if (offline == null) {
      return _crearOnline(incidencia);
    }
    IncidenciaVehiculoEntity? creada;
    await offline.enviarOEncolar(
      tipo: tipoOperacion,
      clave: incidencia.id,
      payload: IncidenciaVehiculoSupabaseModel.fromEntity(incidencia).toJson(),
      creadaEn: incidencia.fechaReporte,
      enviar: () async => creada = await _crearOnline(incidencia),
    );
    return creada ?? incidencia;
  }

  /// Alta en el servidor: valida el kilometraje y lo actualiza en el vehículo
  Future<IncidenciaVehiculoEntity> _crearOnline(IncidenciaVehiculoEntity incidencia) async {
    debugPrint(
        '📦 IncidenciasRepository: Creando incidencia para vehículo: ${incidencia.vehiculoId}');

    try {
      // VALIDACIÓN 1: Si se reporta kilometraje, validar que no sea inferior al actual
      if (incidencia.kilometrajeReporte != null) {
        debugPrint(
            '📦 IncidenciasRepository: 🔍 Validando kilometraje reportado: ${incidencia.kilometrajeReporte} km');

        // Obtener el vehículo para verificar su kilometraje actual
        final VehiculoEntity? vehiculo =
            await _vehiculosDataSource.getById(incidencia.vehiculoId);

        if (vehiculo == null) {
          throw Exception(
              'Vehículo con ID ${incidencia.vehiculoId} no encontrado');
        }

        final double kmActual = vehiculo.kmActual ?? 0.0;
        final double kmReportado = incidencia.kilometrajeReporte!;

        debugPrint(
            '📦 IncidenciasRepository: 📊 KM actual del vehículo: $kmActual km');
        debugPrint(
            '📦 IncidenciasRepository: 📊 KM reportado en incidencia: $kmReportado km');

        // Validar que el kilometraje reportado NO sea inferior al actual
        if (kmReportado < kmActual) {
          debugPrint(
              '📦 IncidenciasRepository: ❌ VALIDACIÓN FALLIDA: KM reportado ($kmReportado km) es inferior al KM actual ($kmActual km)');
          throw ArgumentError(
              'El kilometraje reportado ($kmReportado km) no puede ser inferior al kilometraje actual del vehículo ($kmActual km)');
        }

        debugPrint(
            '📦 IncidenciasRepository: ✅ Validación de kilometraje exitosa');

        // Crear la incidencia
        final IncidenciaVehiculoEntity incidenciaCreada =
            await _dataSource.create(incidencia);

        debugPrint(
            '📦 IncidenciasRepository: ✅ Incidencia creada con ID: ${incidenciaCreada.id}');

        // ACTUALIZACIÓN: Actualizar el kilometraje del vehículo
        debugPrint(
            '📦 IncidenciasRepository: 🔄 Actualizando kilometraje del vehículo a $kmReportado km');

        final VehiculoEntity vehiculoActualizado = vehiculo.copyWith(
          kmActual: kmReportado,
          updatedAt: DateTime.now(),
        );

        await _vehiculosDataSource.update(vehiculoActualizado);

        debugPrint(
            '📦 IncidenciasRepository: ✅ Kilometraje del vehículo actualizado correctamente');

        return incidenciaCreada;
      } else {
        // Si no se reporta kilometraje, solo crear la incidencia
        debugPrint(
            '📦 IncidenciasRepository: ℹ️ No se reportó kilometraje, solo se crea la incidencia');
        final IncidenciaVehiculoEntity incidenciaCreada =
            await _dataSource.create(incidencia);
        debugPrint(
            '📦 IncidenciasRepository: ✅ Incidencia creada con ID: ${incidenciaCreada.id}');
        return incidenciaCreada;
      }
    } catch (e) {
      debugPrint('📦 IncidenciasRepository: ❌ Error al crear incidencia: $e');
      rethrow;
    }
  }

  @override
  Future<IncidenciaVehiculoEntity> update(
      IncidenciaVehiculoEntity incidencia) async {
    debugPrint(
        '📦 IncidenciasRepository: Actualizando incidencia ID: ${incidencia.id}');
    return await _dataSource.update(incidencia);
  }

  @override
  Future<void> delete(String id) async {
    debugPrint('📦 IncidenciasRepository: Eliminando incidencia ID: $id');
    return await _dataSource.delete(id);
  }

  @override
  Future<String> subirFoto({
    required String empresaId,
    required String incidenciaId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    debugPrint('📦 IncidenciasRepository: Subiendo foto de la incidencia $incidenciaId');
    return await _dataSource.subirFoto(
      empresaId: empresaId,
      incidenciaId: incidenciaId,
      bytes: bytes,
      fileName: fileName,
    );
  }

  @override
  Stream<List<IncidenciaVehiculoEntity>> watchByVehiculoId(
      String vehiculoId) {
    debugPrint(
        '📦 IncidenciasRepository: Observando incidencias del vehículo: $vehiculoId');
    return _dataSource.watchByVehiculoId(vehiculoId);
  }
}
