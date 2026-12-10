import '../../tipos_ausencia/entities/tipo_ausencia_entity.dart';
import '../entities/cupo_ausencia_personal_entity.dart';
import '../entities/saldo_ausencia_entity.dart';

/// DTO de una fila de la RPC `fn_saldos_ausencia`
class SaldoAusenciaSupabaseModel {
  const SaldoAusenciaSupabaseModel(this._json);

  factory SaldoAusenciaSupabaseModel.fromJson(Map<String, dynamic> json) => SaldoAusenciaSupabaseModel(json);

  final Map<String, dynamic> _json;

  int _entero(String clave) => (_json[clave] as num?)?.toInt() ?? 0;

  SaldoAusenciaEntity toEntity() {
    return SaldoAusenciaEntity(
      idTipoAusencia: _json['id_tipo_ausencia'] as String,
      nombre: _json['nombre'] as String? ?? '',
      esVacaciones: _json['es_vacaciones'] as bool? ?? false,
      diasTotales: _entero('dias_totales'),
      diasAprobados: _entero('dias_aprobados'),
      diasPendientes: _entero('dias_pendientes'),
      diasDisponibles: _entero('dias_disponibles'),
      ajustado: _json['ajustado'] as bool? ?? false,
      computoDias: ComputoDias.fromValor(_json['computo_dias'] as String?),
    );
  }
}

/// DTO de la tabla `cupos_ausencia_personal`
class CupoAusenciaPersonalSupabaseModel {
  const CupoAusenciaPersonalSupabaseModel(this.entity);

  factory CupoAusenciaPersonalSupabaseModel.fromJson(Map<String, dynamic> json) {
    return CupoAusenciaPersonalSupabaseModel(
      CupoAusenciaPersonalEntity(
        id: json['id'] as String?,
        idPersonal: json['id_personal'] as String,
        idTipoAusencia: json['id_tipo_ausencia'] as String,
        anio: (json['anio'] as num).toInt(),
        dias: (json['dias'] as num).toInt(),
        observaciones: json['observaciones'] as String?,
      ),
    );
  }

  final CupoAusenciaPersonalEntity entity;

  CupoAusenciaPersonalEntity toEntity() => entity;

  /// JSON para upsert (sin id: la clave es personal + motivo + año)
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id_personal': entity.idPersonal,
        'id_tipo_ausencia': entity.idTipoAusencia,
        'anio': entity.anio,
        'dias': entity.dias,
        'observaciones': entity.observaciones,
      };
}
