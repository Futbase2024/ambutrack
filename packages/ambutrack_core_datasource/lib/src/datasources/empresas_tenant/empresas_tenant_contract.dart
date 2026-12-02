import 'dart:typed_data';

import 'entities/empresa_tenant_entity.dart';

/// Contrato del datasource de empresas (multi-tenant, tabla `empresas`).
///
/// Las altas/bajas de empresas se hacen en BD; desde la app solo se editan
/// los datos que aparecen en los documentos (razón social, contacto, logo).
abstract class EmpresasTenantDataSource {
  Future<List<EmpresaTenantEntity>> getAll();
  Future<EmpresaTenantEntity?> getById(String id);

  /// Actualiza los datos de documentos de la empresa (incluida `logo_url`)
  Future<EmpresaTenantEntity> update(EmpresaTenantEntity empresa);

  /// Sube el logo al bucket `empresas-logos` y devuelve su URL pública
  Future<String> subirLogo({required String empresaId, required Uint8List bytes, required String extension});

  /// Borra los logos almacenados de la empresa
  Future<void> eliminarLogos(String empresaId);
}
