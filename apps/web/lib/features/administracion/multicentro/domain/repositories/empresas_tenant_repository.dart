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

  /// True si el usuario autenticado es superadmin de plataforma
  Future<bool> esSuperadmin();

  /// Cambia la empresa activa del propio usuario (solo superadmin). Requiere recargar la app.
  Future<void> cambiarEmpresaActiva(String empresaId);

  /// Alta de empresa con sus catálogos base (solo superadmin). Devuelve el id creado.
  Future<String> altaEmpresa({
    required String nombre,
    String? cif,
    String? email,
    String? telefono,
    String? direccion,
  });

  /// Parámetros de funcionamiento de la empresa del usuario (con los valores por defecto aplicados)
  Future<ParametrosEmpresaEntity> getParametros();

  /// Guarda los parámetros (solo administración) y devuelve los vigentes
  Future<ParametrosEmpresaEntity> guardarParametros(ParametrosEmpresaEntity parametros);
}
