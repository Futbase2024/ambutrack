import '../entities/repuesto_taller_entity.dart';

/// Model: serialización JSON de trepuestos_taller
class RepuestoTallerSupabaseModel {
  const RepuestoTallerSupabaseModel({
    required this.id,
    required this.empresaId,
    required this.nombre,
    required this.familia,
    required this.stockActual,
    required this.stockMinimo,
    required this.activo,
    required this.createdAt,
    this.codigo,
    this.descripcion,
    this.ubicacion,
    this.proveedorId,
    this.precioUnitario,
    this.updatedAt,
  });

  factory RepuestoTallerSupabaseModel.fromJson(Map<String, dynamic> json) {
    return RepuestoTallerSupabaseModel(
      id: json['id'] as String,
      empresaId: json['empresa_id'] as String,
      codigo: json['codigo'] as String?,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String?,
      familia: json['familia'] as String? ?? 'otros',
      stockActual: (json['stock_actual'] as num?)?.toInt() ?? 0,
      stockMinimo: (json['stock_minimo'] as num?)?.toInt() ?? 0,
      ubicacion: json['ubicacion'] as String?,
      proveedorId: json['proveedor_id'] as String?,
      precioUnitario: (json['precio_unitario'] as num?)?.toDouble(),
      activo: json['activo'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : null,
    );
  }

  factory RepuestoTallerSupabaseModel.fromEntity(RepuestoTallerEntity e) {
    return RepuestoTallerSupabaseModel(
      id: e.id,
      empresaId: e.empresaId,
      codigo: e.codigo,
      nombre: e.nombre,
      descripcion: e.descripcion,
      familia: e.familia.value,
      stockActual: e.stockActual,
      stockMinimo: e.stockMinimo,
      ubicacion: e.ubicacion,
      proveedorId: e.proveedorId,
      precioUnitario: e.precioUnitario,
      activo: e.activo,
      createdAt: e.createdAt,
      updatedAt: e.updatedAt,
    );
  }

  final String id;
  final String empresaId;
  final String? codigo;
  final String nombre;
  final String? descripcion;
  final String familia;
  final int stockActual;
  final int stockMinimo;
  final String? ubicacion;
  final String? proveedorId;
  final double? precioUnitario;
  final bool activo;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// JSON para insertar/actualizar (los nulos se envían para poder vaciar campos)
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'empresa_id': empresaId,
      'codigo': codigo,
      'nombre': nombre,
      'descripcion': descripcion,
      'familia': familia,
      'stock_actual': stockActual,
      'stock_minimo': stockMinimo,
      'ubicacion': ubicacion,
      'proveedor_id': proveedorId,
      'precio_unitario': precioUnitario,
      'activo': activo,
    };
  }

  RepuestoTallerEntity toEntity() {
    return RepuestoTallerEntity(
      id: id,
      empresaId: empresaId,
      codigo: codigo,
      nombre: nombre,
      descripcion: descripcion,
      familia: FamiliaRepuesto.fromString(familia),
      stockActual: stockActual,
      stockMinimo: stockMinimo,
      ubicacion: ubicacion,
      proveedorId: proveedorId,
      precioUnitario: precioUnitario,
      activo: activo,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
