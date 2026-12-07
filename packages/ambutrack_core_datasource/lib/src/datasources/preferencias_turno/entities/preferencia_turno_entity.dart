import 'package:equatable/equatable.dart';

import '../../turnos/entities/turno_entity.dart';

/// Preferencias de turno de un empleado (tabla `tpreferencias_turno_personal`).
///
/// La generación automática del cuadrante intenta asignar primero a quien
/// las cumple. Todas son opcionales: un campo vacío significa "sin preferencia".
class PreferenciaTurnoEntity extends Equatable {
  const PreferenciaTurnoEntity({
    required this.personalId,
    this.id,
    this.tipoTurnoPreferido,
    this.diasSemanaPreferidos = const <int>[],
    this.horasMaximasSemanales,
    this.observaciones,
    this.activo = true,
    this.updatedAt,
  });

  final String? id;

  /// Id de `tpersonal`
  final String personalId;

  /// Mañana, tarde o noche (null = cualquiera)
  final TipoTurno? tipoTurnoPreferido;

  /// 1 = lunes … 7 = domingo (vacío = cualquier día)
  final List<int> diasSemanaPreferidos;

  /// Tope personal de horas por semana (null = solo el límite legal)
  final int? horasMaximasSemanales;

  final String? observaciones;

  /// Si es false, la generación la ignora
  final bool activo;

  final DateTime? updatedAt;

  /// True si no expresa ninguna preferencia
  bool get vacia => tipoTurnoPreferido == null && diasSemanaPreferidos.isEmpty && horasMaximasSemanales == null;

  PreferenciaTurnoEntity copyWith({
    TipoTurno? tipoTurnoPreferido,
    bool limpiarTipoTurno = false,
    List<int>? diasSemanaPreferidos,
    int? horasMaximasSemanales,
    bool limpiarHoras = false,
    String? observaciones,
    bool? activo,
  }) {
    return PreferenciaTurnoEntity(
      id: id,
      personalId: personalId,
      tipoTurnoPreferido: limpiarTipoTurno ? null : (tipoTurnoPreferido ?? this.tipoTurnoPreferido),
      diasSemanaPreferidos: diasSemanaPreferidos ?? this.diasSemanaPreferidos,
      horasMaximasSemanales: limpiarHoras ? null : (horasMaximasSemanales ?? this.horasMaximasSemanales),
      observaciones: observaciones ?? this.observaciones,
      activo: activo ?? this.activo,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        personalId,
        tipoTurnoPreferido,
        diasSemanaPreferidos,
        horasMaximasSemanales,
        observaciones,
        activo,
        updatedAt,
      ];
}
