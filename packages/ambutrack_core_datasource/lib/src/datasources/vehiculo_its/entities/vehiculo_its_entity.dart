import 'package:equatable/equatable.dart';

/// Resultado de una Inspección Técnico-Sanitaria
enum ItsResultado {
  favorable('favorable', 'Favorable'),
  favorableConDeficiencias('favorable_con_deficiencias', 'Favorable con deficiencias'),
  desfavorable('desfavorable', 'Desfavorable');

  const ItsResultado(this.valor, this.etiqueta);

  /// Valor en BD
  final String valor;
  final String etiqueta;

  static ItsResultado desde(String? valor) =>
      ItsResultado.values.firstWhere((ItsResultado r) => r.valor == valor, orElse: () => ItsResultado.favorable);
}

/// Gravedad de una deficiencia detectada en la ITS
enum ItsGravedad {
  leve('leve', 'Leve'),
  grave('grave', 'Grave');

  const ItsGravedad(this.valor, this.etiqueta);

  final String valor;
  final String etiqueta;

  static ItsGravedad desde(String? valor) =>
      ItsGravedad.values.firstWhere((ItsGravedad g) => g.valor == valor, orElse: () => ItsGravedad.leve);
}

/// Deficiencia anotada en una ITS (`vehiculo_its.deficiencias`)
class ItsDeficiencia extends Equatable {
  const ItsDeficiencia({
    required this.descripcion,
    this.gravedad = ItsGravedad.leve,
    this.subsanada = false,
    this.fechaSubsanacion,
  });

  final String descripcion;
  final ItsGravedad gravedad;
  final bool subsanada;
  final DateTime? fechaSubsanacion;

  ItsDeficiencia copyWith({String? descripcion, ItsGravedad? gravedad, bool? subsanada, DateTime? fechaSubsanacion}) {
    return ItsDeficiencia(
      descripcion: descripcion ?? this.descripcion,
      gravedad: gravedad ?? this.gravedad,
      subsanada: subsanada ?? this.subsanada,
      fechaSubsanacion: fechaSubsanacion ?? this.fechaSubsanacion,
    );
  }

  @override
  List<Object?> get props => <Object?>[descripcion, gravedad, subsanada, fechaSubsanacion];
}

/// Registro de una Inspección Técnico-Sanitaria de un vehículo (`vehiculo_its`)
class VehiculoItsEntity extends Equatable {
  const VehiculoItsEntity({
    required this.id,
    required this.vehiculoId,
    required this.fechaInspeccion,
    required this.resultado,
    required this.entidadCertificadora,
    this.numeroCertificado,
    this.documentoPath,
    this.fechaVencimiento,
    this.deficiencias = const <ItsDeficiencia>[],
    this.observaciones,
    this.createdAt,
    this.updatedAt,
  });

  /// Vacío al crear (lo asigna la BD)
  final String id;
  final String vehiculoId;

  /// Fecha (día) de la inspección
  final DateTime fechaInspeccion;
  final ItsResultado resultado;
  final String entidadCertificadora;
  final String? numeroCertificado;

  /// Ruta en el bucket privado `documentos` (its/{empresa}/{vehiculo}/{fichero})
  final String? documentoPath;

  /// Si es null al crear, la BD la calcula con el intervalo del vehículo. Siempre null si es desfavorable
  final DateTime? fechaVencimiento;
  final List<ItsDeficiencia> deficiencias;
  final String? observaciones;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get deficienciasPendientes => deficiencias.where((ItsDeficiencia d) => !d.subsanada).length;

  VehiculoItsEntity copyWith({
    String? id,
    String? vehiculoId,
    DateTime? fechaInspeccion,
    ItsResultado? resultado,
    String? entidadCertificadora,
    String? numeroCertificado,
    String? documentoPath,
    DateTime? fechaVencimiento,
    bool limpiarVencimiento = false,
    List<ItsDeficiencia>? deficiencias,
    String? observaciones,
  }) {
    return VehiculoItsEntity(
      id: id ?? this.id,
      vehiculoId: vehiculoId ?? this.vehiculoId,
      fechaInspeccion: fechaInspeccion ?? this.fechaInspeccion,
      resultado: resultado ?? this.resultado,
      entidadCertificadora: entidadCertificadora ?? this.entidadCertificadora,
      numeroCertificado: numeroCertificado ?? this.numeroCertificado,
      documentoPath: documentoPath ?? this.documentoPath,
      fechaVencimiento: limpiarVencimiento ? null : (fechaVencimiento ?? this.fechaVencimiento),
      deficiencias: deficiencias ?? this.deficiencias,
      observaciones: observaciones ?? this.observaciones,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    vehiculoId,
    fechaInspeccion,
    resultado,
    entidadCertificadora,
    numeroCertificado,
    documentoPath,
    fechaVencimiento,
    deficiencias,
    observaciones,
    updatedAt,
  ];
}
