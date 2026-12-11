import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/administracion/multicentro/domain/repositories/empresas_tenant_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Implementación pass-through del repositorio de empresas
@LazySingleton(as: EmpresasTenantRepository)
class EmpresasTenantRepositoryImpl implements EmpresasTenantRepository {
  EmpresasTenantRepositoryImpl() : _dataSource = EmpresasTenantDataSourceFactory.createSupabase();

  final EmpresasTenantDataSource _dataSource;

  @override
  Future<List<EmpresaTenantEntity>> getAll() async {
    debugPrint('📦 EmpresasTenantRepository: Solicitando empresas...');
    return _dataSource.getAll();
  }

  @override
  Future<EmpresaTenantEntity?> getById(String id) async {
    return _dataSource.getById(id);
  }

  @override
  Future<EmpresaTenantEntity> update(EmpresaTenantEntity empresa) async {
    debugPrint('📦 EmpresasTenantRepository: Actualizando empresa ${empresa.nombre}');
    return _dataSource.update(empresa);
  }

  @override
  Future<String> subirLogo({required String empresaId, required Uint8List bytes, required String extension}) async {
    debugPrint('📦 EmpresasTenantRepository: Subiendo logo (${bytes.length} bytes)');
    return _dataSource.subirLogo(empresaId: empresaId, bytes: bytes, extension: extension);
  }

  @override
  Future<void> eliminarLogos(String empresaId) async {
    return _dataSource.eliminarLogos(empresaId);
  }

  @override
  Future<bool> esSuperadmin() async {
    return _dataSource.esSuperadmin();
  }

  @override
  Future<void> cambiarEmpresaActiva(String empresaId) async {
    debugPrint('📦 EmpresasTenantRepository: Cambiando empresa activa a $empresaId');
    return _dataSource.cambiarEmpresaActiva(empresaId);
  }

  @override
  Future<String> altaEmpresa({
    required String nombre,
    String? cif,
    String? email,
    String? telefono,
    String? direccion,
  }) async {
    debugPrint('📦 EmpresasTenantRepository: Alta de empresa $nombre');
    return _dataSource.altaEmpresa(
      nombre: nombre,
      cif: cif,
      email: email,
      telefono: telefono,
      direccion: direccion,
    );
  }

  @override
  Future<ParametrosEmpresaEntity> getParametros() async {
    return _dataSource.getParametros();
  }

  @override
  Future<ParametrosEmpresaEntity> guardarParametros(ParametrosEmpresaEntity parametros) async {
    debugPrint('📦 EmpresasTenantRepository: Guardando parámetros de empresa');
    return _dataSource.guardarParametros(parametros);
  }
}
