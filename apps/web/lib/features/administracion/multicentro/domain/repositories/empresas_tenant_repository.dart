import 'dart:typed_data';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Contrato del repositorio de empresas (multi-tenant, tabla `empresas`)
abstract class EmpresasTenantRepository {
  Future<List<EmpresaTenantEntity>> getAll();
  Future<EmpresaTenantEntity?> getById(String id);

  /// Actualiza los datos que aparecen en los documentos (incluido el logo)
  Future<EmpresaTenantEntity> update(EmpresaTenantEntity empresa);

  /// Sube el logo y devuelve su URL pública
  Future<String> subirLogo({required String empresaId, required Uint8List bytes, required String extension});

  /// Elimina los logos almacenados de la empresa
  Future<void> eliminarLogos(String empresaId);
}
