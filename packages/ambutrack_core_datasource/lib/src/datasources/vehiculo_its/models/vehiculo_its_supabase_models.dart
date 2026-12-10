import '../entities/its_estado_vehiculo_entity.dart';
import '../entities/vehiculo_its_entity.dart';

String? _texto(Object? v) {
  final String? s = v?.toString();
  return (s == null || s.trim().isEmpty) ? null : s;
}

/// Fecha de tipo DATE: día local sin conversión de zona
DateTime? _dia(Object? v) => DateTime.tryParse(v?.toString() ?? '');

DateTime? _instante(Object? v) => DateTime.tryParse(v?.toString() ?? '')?.toLocal();

int? _entero(Object? v) => v is num ? v.toInt() : num.tryParse(v?.toString() ?? '')?.toInt();

String? _diaJson(DateTime? d) => d == null
    ? null
    : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Deficiencia dentro del JSON `vehiculo_its.deficiencias`
class ItsDeficienciaSupabaseModel {
  const ItsDeficienciaSupabaseModel._();

  static ItsDeficiencia fromJson(Map<String, dynamic> json) => ItsDeficiencia(
    descripcion: json['descripcion']?.toString() ?? '',
    gravedad: ItsGravedad.desde(json['gravedad']?.toString()),
    subsanada: json['subsanada'] == true,
    fechaSubsanacion: _dia(json['fecha_subsanacion']),
  );

  static Map<String, dynamic> toJson(ItsDeficiencia d) => <String, dynamic>{
    'descripcion': d.descripcion.trim(),
    'gravedad': d.gravedad.valor,
    'subsanada': d.subsanada,
    'fecha_subsanacion': _diaJson(d.fechaSubsanacion),
  };
}

/// Fila de `vehiculo_its`
class VehiculoItsSupabaseModel {
  const VehiculoItsSupabaseModel(this.json);

  factory VehiculoItsSupabaseModel.fromJson(Map<String, dynamic> json) => VehiculoItsSupabaseModel(json);

  final Map<String, dynamic> json;

  VehiculoItsEntity toEntity() {
    final Object? defs = json['deficiencias'];
    return VehiculoItsEntity(
      id: json['id']?.toString() ?? '',
      vehiculoId: json['vehiculo_id']?.toString() ?? '',
      fechaInspeccion: _dia(json['fecha_inspeccion']) ?? DateTime.now(),
      resultado: ItsResultado.desde(json['resultado']?.toString()),
      entidadCertificadora: json['entidad_certificadora']?.toString() ?? '',
      numeroCertificado: _texto(json['numero_certificado']),
      documentoPath: _texto(json['documento_path']),
      fechaVencimiento: _dia(json['fecha_vencimiento']),
      deficiencias: defs is List
          ? defs.whereType<Map<String, dynamic>>().map(ItsDeficienciaSupabaseModel.fromJson).toList()
          : const <ItsDeficiencia>[],
      observaciones: _texto(json['observaciones']),
      createdAt: _instante(json['created_at']),
      updatedAt: _instante(json['updated_at']),
    );
  }

  /// Columnas editables (insert/update). La BD calcula el vencimiento si va a null
  static Map<String, dynamic> toJson(VehiculoItsEntity e) => <String, dynamic>{
    'vehiculo_id': e.vehiculoId,
    'fecha_inspeccion': _diaJson(e.fechaInspeccion),
    'resultado': e.resultado.valor,
    'entidad_certificadora': e.entidadCertificadora.trim(),
    'numero_certificado': _texto(e.numeroCertificado?.trim()),
    'documento_path': e.documentoPath,
    'fecha_vencimiento': e.resultado == ItsResultado.desfavorable ? null : _diaJson(e.fechaVencimiento),
    'deficiencias': e.deficiencias.map(ItsDeficienciaSupabaseModel.toJson).toList(),
    'observaciones': _texto(e.observaciones?.trim()),
  };
}

/// Fila de la vista `v_its_estado_vehiculo`
class ItsEstadoVehiculoSupabaseModel {
  const ItsEstadoVehiculoSupabaseModel(this.json);

  factory ItsEstadoVehiculoSupabaseModel.fromJson(Map<String, dynamic> json) => ItsEstadoVehiculoSupabaseModel(json);

  final Map<String, dynamic> json;

  ItsEstadoVehiculoEntity toEntity() {
    final String? resultado = _texto(json['resultado']);
    return ItsEstadoVehiculoEntity(
      vehiculoId: json['vehiculo_id']?.toString() ?? '',
      matricula: (json['matricula']?.toString() ?? '').toUpperCase(),
      marca: _texto(json['marca']),
      modelo: _texto(json['modelo']),
      estadoVehiculo: _texto(json['estado_vehiculo']),
      itsIntervaloMeses: _entero(json['its_intervalo_meses']) ?? 24,
      estado: ItsEstado.desde(json['estado']?.toString()),
      itsId: _texto(json['its_id']),
      fechaInspeccion: _dia(json['fecha_inspeccion']),
      resultado: resultado == null ? null : ItsResultado.desde(resultado),
      entidadCertificadora: _texto(json['entidad_certificadora']),
      numeroCertificado: _texto(json['numero_certificado']),
      documentoPath: _texto(json['documento_path']),
      fechaVencimiento: _dia(json['fecha_vencimiento']),
      diasRestantes: _entero(json['dias_restantes']),
      deficienciasPendientes: _entero(json['deficiencias_pendientes']) ?? 0,
    );
  }
}
