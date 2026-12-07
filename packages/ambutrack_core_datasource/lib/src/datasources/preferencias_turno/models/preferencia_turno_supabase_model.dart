import '../../turnos/entities/turno_entity.dart';
import '../entities/preferencia_turno_entity.dart';

/// DTO de la tabla `tpreferencias_turno_personal`
class PreferenciaTurnoSupabaseModel {
  const PreferenciaTurnoSupabaseModel({
    required this.personalId,
    this.id,
    this.tipoTurnoPreferido,
    this.diasSemanaPreferidos = const <int>[],
    this.horasMaximasSemanales,
    this.observaciones,
    this.activo = true,
    this.updatedAt,
  });

  factory PreferenciaTurnoSupabaseModel.fromJson(Map<String, dynamic> json) {
    final Object? dias = json['dias_semana_preferidos'];
    return PreferenciaTurnoSupabaseModel(
      id: json['id'] as String?,
      personalId: json['personal_id'] as String,
      tipoTurnoPreferido: json['tipo_turno_preferido'] as String?,
      diasSemanaPreferidos: dias is List ? dias.map((Object? d) => (d as num).toInt()).toList() : const <int>[],
      horasMaximasSemanales: (json['horas_maximas_semanales'] as num?)?.toInt(),
      observaciones: json['observaciones'] as String?,
      activo: json['activo'] as bool? ?? true,
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }

  factory PreferenciaTurnoSupabaseModel.fromEntity(PreferenciaTurnoEntity e) {
    return PreferenciaTurnoSupabaseModel(
      id: e.id,
      personalId: e.personalId,
      tipoTurnoPreferido: e.tipoTurnoPreferido?.name,
      diasSemanaPreferidos: (List<int>.of(e.diasSemanaPreferidos)..sort()).toSet().toList(),
      horasMaximasSemanales: e.horasMaximasSemanales,
      observaciones: (e.observaciones?.trim().isEmpty ?? true) ? null : e.observaciones!.trim(),
      activo: e.activo,
    );
  }

  final String? id;
  final String personalId;

  /// 'manana' | 'tarde' | 'noche' | null
  final String? tipoTurnoPreferido;
  final List<int> diasSemanaPreferidos;
  final int? horasMaximasSemanales;
  final String? observaciones;
  final bool activo;
  final DateTime? updatedAt;

  /// Fila para upsert por `personal_id` (id y fechas los pone la BD)
  Map<String, dynamic> toJson() => <String, dynamic>{
        'personal_id': personalId,
        'tipo_turno_preferido': tipoTurnoPreferido,
        'dias_semana_preferidos': diasSemanaPreferidos,
        'horas_maximas_semanales': horasMaximasSemanales,
        'observaciones': observaciones,
        'activo': activo,
      };

  PreferenciaTurnoEntity toEntity() => PreferenciaTurnoEntity(
        id: id,
        personalId: personalId,
        tipoTurnoPreferido: _tipo(tipoTurnoPreferido),
        diasSemanaPreferidos: diasSemanaPreferidos,
        horasMaximasSemanales: horasMaximasSemanales,
        observaciones: observaciones,
        activo: activo,
        updatedAt: updatedAt,
      );

  static TipoTurno? _tipo(String? value) {
    for (final TipoTurno t in TipoTurno.values) {
      if (t.name == value && t != TipoTurno.personalizado) {
        return t;
      }
    }
    return null;
  }
}
