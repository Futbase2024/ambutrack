import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/perfil_repository.dart';

/// Implementación pass-through de [PerfilRepository]
class PerfilRepositoryImpl implements PerfilRepository {
  PerfilRepositoryImpl() : _empresas = EmpresasTenantDataSourceFactory.createSupabase();

  final EmpresasTenantDataSource _empresas;

  @override
  Future<String?> obtenerNombreEmpresa(String empresaId) async {
    debugPrint('📦 [PerfilRepository] Nombre de la empresa $empresaId');
    final EmpresaTenantEntity? empresa = await _empresas.getById(empresaId);
    return empresa?.nombre;
  }
}
