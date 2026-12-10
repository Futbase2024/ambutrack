import 'package:equatable/equatable.dart';

import 'vehiculo_its_entity.dart';

/// Estado de la ITS de un vehículo (vista `v_its_estado_vehiculo`)
enum ItsEstado {
  sinIts('sin_its', 'Sin ITS'),
  vigente('vigente', 'Vigente'),
  proxima('proxima', 'Próxima a vencer'),
  critica('critica', 'Vence en ≤ 7 días'),
  caducada('caducada', 'Caducada'),
  desfavorable('desfavorable', 'Desfavorable');

  const ItsEstado(this.valor, this.etiqueta);

  final String valor;
  final String etiqueta;

  /// true si el vehículo no se puede asignar (salvo que lo fuerce administración)
  bool get bloqueaAsignacion => this == ItsEstado.caducada || this == ItsEstado.desfavorable;

  static ItsEstado desde(String? valor) =>
      ItsEstado.values.firstWhere((ItsEstado e) => e.valor == valor, orElse: () => ItsEstado.sinIts);
}

/// Situación actual de la ITS de un vehículo (última inspección registrada)
class ItsEstadoVehiculoEntity extends Equatable {
  const ItsEstadoVehiculoEntity({
    required this.vehiculoId,
    required this.matricula,
    required this.itsIntervaloMeses,
    required this.estado,
    this.marca,
    this.modelo,
    this.estadoVehiculo,
    this.itsId,
    this.fechaInspeccion,
    this.resultado,
    this.entidadCertificadora,
    this.numeroCertificado,
    this.documentoPath,
    this.fechaVencimiento,
    this.diasRestantes,
    this.deficienciasPendientes = 0,
  });

  final String vehiculoId;
  final String matricula;
  final String? marca;
  final String? modelo;
  final String? estadoVehiculo;
  final int itsIntervaloMeses;
  final ItsEstado estado;

  /// Datos de la última ITS (null si [estado] es [ItsEstado.sinIts])
  final String? itsId;
  final DateTime? fechaInspeccion;
  final ItsResultado? resultado;
  final String? entidadCertificadora;
  final String? numeroCertificado;
  final String? documentoPath;
  final DateTime? fechaVencimiento;

  /// Días hasta el vencimiento (negativo si ya venció)
  final int? diasRestantes;
  final int deficienciasPendientes;

  String get marcaModelo => <String?>[marca, modelo].whereType<String>().join(' ').trim();

  /// true si la ITS impide asignar el vehículo el día [fecha].
  ///
  /// Misma regla que `fn_vehiculo_its_bloqueado` en la BD: la última ITS es
  /// desfavorable o vence antes de [fecha]. Sin ITS no se bloquea.
  bool bloqueaEn(DateTime fecha) {
    if (resultado == ItsResultado.desfavorable) {
      return true;
    }
    final DateTime? vence = fechaVencimiento;
    if (vence == null) {
      return false;
    }
    final DateTime dia = DateTime(fecha.year, fecha.month, fecha.day);
    return DateTime(vence.year, vence.month, vence.day).isBefore(dia);
  }

  @override
  List<Object?> get props => <Object?>[
    vehiculoId,
    matricula,
    itsIntervaloMeses,
    estado,
    itsId,
    fechaInspeccion,
    resultado,
    fechaVencimiento,
    diasRestantes,
    deficienciasPendientes,
  ];
}
