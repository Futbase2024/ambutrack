import 'package:equatable/equatable.dart';

/// Entity: Empresa de la tabla `empresas` (multi-tenant).
///
/// Cada usuario de la tabla `usuarios` pertenece a una empresa mediante
/// `usuarios.empresa_id`. No confundir con la tabla `tempresas`
/// (empresas contratantes del personal).
class EmpresaTenantEntity extends Equatable {
  const EmpresaTenantEntity({
    required this.id,
    required this.nombre,
    this.cif,
    this.razonSocial,
    this.direccion,
    this.telefono,
    this.email,
    this.activo = true,
    this.logoUrl,
    this.configuracion = const <String, dynamic>{},
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String nombre;
  final String? cif;
  final String? razonSocial;
  final String? direccion;
  final String? telefono;
  final String? email;
  final bool activo;
  final String? logoUrl;

  /// Columna JSONB `configuracion` (parámetros propios de la empresa)
  final Map<String, dynamic> configuracion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Copia; los campos anulables usan funciones para poder ponerlos a null
  EmpresaTenantEntity copyWith({
    String? Function()? cif,
    String? Function()? razonSocial,
    String? Function()? direccion,
    String? Function()? telefono,
    String? Function()? email,
    String? Function()? logoUrl,
  }) {
    return EmpresaTenantEntity(
      id: id,
      nombre: nombre,
      cif: cif != null ? cif() : this.cif,
      razonSocial: razonSocial != null ? razonSocial() : this.razonSocial,
      direccion: direccion != null ? direccion() : this.direccion,
      telefono: telefono != null ? telefono() : this.telefono,
      email: email != null ? email() : this.email,
      activo: activo,
      logoUrl: logoUrl != null ? logoUrl() : this.logoUrl,
      configuracion: configuracion,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        nombre,
        cif,
        razonSocial,
        direccion,
        telefono,
        email,
        activo,
        logoUrl,
        configuracion,
        createdAt,
        updatedAt,
      ];
}
