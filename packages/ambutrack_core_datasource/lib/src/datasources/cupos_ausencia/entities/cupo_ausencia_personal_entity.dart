import 'package:equatable/equatable.dart';

/// Ajuste de días anuales de un trabajador para un motivo y año
///
/// Si no existe, vale el valor por defecto de la empresa
/// (`TipoAusenciaEntity.diasAnuales`).
class CupoAusenciaPersonalEntity extends Equatable {
  const CupoAusenciaPersonalEntity({
    this.id,
    required this.idPersonal,
    required this.idTipoAusencia,
    required this.anio,
    required this.dias,
    this.observaciones,
  });

  /// `null` al crear
  final String? id;
  final String idPersonal;
  final String idTipoAusencia;
  final int anio;
  final int dias;
  final String? observaciones;

  CupoAusenciaPersonalEntity copyWith({int? dias, String? observaciones}) {
    return CupoAusenciaPersonalEntity(
      id: id,
      idPersonal: idPersonal,
      idTipoAusencia: idTipoAusencia,
      anio: anio,
      dias: dias ?? this.dias,
      observaciones: observaciones ?? this.observaciones,
    );
  }

  @override
  List<Object?> get props => <Object?>[id, idPersonal, idTipoAusencia, anio, dias, observaciones];
}
