import 'package:equatable/equatable.dart';

/// Familias de repuestos del taller
enum FamiliaRepuesto {
  frenos('frenos', 'Frenos'),
  embrague('embrague', 'Embrague'),
  correas('correas', 'Correas'),
  lubricantesFiltros('lubricantes_filtros', 'Lubricantes y filtros'),
  electricidad('electricidad', 'Electricidad'),
  climatizacion('climatizacion', 'Climatización'),
  carroceria('carroceria', 'Carrocería'),
  motor('motor', 'Motor'),
  suspension('suspension', 'Suspensión'),
  otros('otros', 'Otros');

  const FamiliaRepuesto(this.value, this.displayName);

  final String value;
  final String displayName;

  static FamiliaRepuesto fromString(String? value) {
    return FamiliaRepuesto.values.firstWhere(
      (FamiliaRepuesto e) => e.value == value,
      orElse: () => FamiliaRepuesto.otros,
    );
  }
}

/// Entity: repuesto del catálogo del taller (con su stock)
class RepuestoTallerEntity extends Equatable {
  const RepuestoTallerEntity({
    required this.id,
    required this.empresaId,
    required this.nombre,
    required this.createdAt,
    this.codigo,
    this.descripcion,
    this.familia = FamiliaRepuesto.otros,
    this.stockActual = 0,
    this.stockMinimo = 0,
    this.ubicacion,
    this.proveedorId,
    this.precioUnitario,
    this.activo = true,
    this.updatedAt,
  });

  final String id;
  final String empresaId;
  final String? codigo;
  final String nombre;
  final String? descripcion;
  final FamiliaRepuesto familia;
  final int stockActual;
  final int stockMinimo;
  final String? ubicacion;
  final String? proveedorId;
  final double? precioUnitario;
  final bool activo;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Stock por debajo (o igual) del mínimo configurado
  bool get bajoMinimo => stockMinimo > 0 && stockActual <= stockMinimo;

  /// Sin unidades disponibles
  bool get agotado => stockActual <= 0;

  /// Marcado como pendiente de revisar en la importación del inventario
  bool get pendienteRevision => descripcion?.contains('REVISAR') ?? false;

  @override
  List<Object?> get props => <Object?>[
        id,
        codigo,
        nombre,
        descripcion,
        familia,
        stockActual,
        stockMinimo,
        ubicacion,
        proveedorId,
        precioUnitario,
        activo,
        updatedAt,
      ];
}
