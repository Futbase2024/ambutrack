import 'dart:typed_data';

import 'entities/empresa_tenant_entity.dart';
import 'entities/parametros_empresa_entity.dart';

/// Contrato del datasource de empresas (multi-tenant, tabla `empresas`).
///
/// Las altas de empresas las hace el superadmin vía RPC `fn_alta_empresa`;
/// desde la app también se editan los datos de documentos (razón social, contacto, logo).
abstract class EmpresasTenantDataSource {
  Future<List<EmpresaTenantEntity>> getAll();
  Future<EmpresaTenantEntity?> getById(String id);

  /// Actualiza los datos de documentos de la empresa (incluida `logo_url`)
  Future<EmpresaTenantEntity> update(EmpresaTenantEntity empresa);

  /// Sube el logo al bucket `empresas-logos` y devuelve su URL pública
  Future<String> subirLogo({required String empresaId, required Uint8List bytes, required String extension});

  /// Borra los logos almacenados de la empresa
  Future<void> eliminarLogos(String empresaId);

  /// True si el usuario autenticado es superadmin de plataforma (RPC `fn_es_superadmin`)
  Future<bool> esSuperadmin();

  /// Cambia la empresa activa del propio usuario (solo superadmin, RPC `fn_cambiar_empresa_activa`).
  /// Tras llamarlo hay que recargar la app entera: la RLS filtra por esa empresa.
  Future<void> cambiarEmpresaActiva(String empresaId);

  /// Da de alta una empresa con sus catálogos base (solo superadmin, RPC `fn_alta_empresa`).
  /// Devuelve el id de la nueva empresa.
  Future<String> altaEmpresa({
    required String nombre,
    String? cif,
    String? email,
    String? telefono,
    String? direccion,
  });

  /// Parámetros de la empresa del usuario (valores por defecto + los guardados)
  Future<ParametrosEmpresaEntity> getParametros();

  /// Guarda los parámetros (solo admin; la RPC valida claves y rangos). Devuelve los efectivos
  Future<ParametrosEmpresaEntity> guardarParametros(ParametrosEmpresaEntity parametros);
}
