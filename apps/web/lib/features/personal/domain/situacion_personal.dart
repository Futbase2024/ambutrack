import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';

/// Tipo de situación de una persona en un día concreto
enum TipoSituacion {
  /// Activa y sin ausencias ese día
  disponible,

  /// Con una ausencia aprobada (baja médica, vacaciones, permiso…)
  ausente,

  /// Con una ausencia solicitada pendiente de aprobar
  pendiente,

  /// Ya no pertenece a la empresa
  inactivo,
}

/// Situación calculada de una persona en un día: no se guarda, sale de
/// `tpersonal.activo` y de las ausencias que cubren ese día.
class SituacionPersonal {
  const SituacionPersonal._(this.tipo, {this.ausencia, this.tipoAusencia});

  /// Situación de [persona] con las ausencias que cubren el día consultado.
  ///
  /// Inactivo manda sobre todo; una ausencia aprobada manda sobre una pendiente.
  factory SituacionPersonal.calcular(
    PersonalEntity persona,
    List<AusenciaEntity> vigentes,
    Map<String, TipoAusenciaEntity> tipos,
  ) {
    if (!persona.activo) {
      return inactivo;
    }
    AusenciaEntity? pendiente;
    for (final AusenciaEntity a in vigentes) {
      if (a.idPersonal != persona.id || !a.activo) {
        continue;
      }
      if (a.estado == EstadoAusencia.aprobada) {
        return SituacionPersonal._(TipoSituacion.ausente, ausencia: a, tipoAusencia: tipos[a.idTipoAusencia]);
      }
      if (a.estado == EstadoAusencia.pendiente) {
        pendiente ??= a;
      }
    }
    if (pendiente != null) {
      return SituacionPersonal._(
        TipoSituacion.pendiente,
        ausencia: pendiente,
        tipoAusencia: tipos[pendiente.idTipoAusencia],
      );
    }
    return disponible;
  }

  static const SituacionPersonal disponible = SituacionPersonal._(TipoSituacion.disponible);
  static const SituacionPersonal inactivo = SituacionPersonal._(TipoSituacion.inactivo);

  final TipoSituacion tipo;

  /// Ausencia que provoca la situación (solo en ausente/pendiente)
  final AusenciaEntity? ausencia;

  /// Motivo de la ausencia (para nombre y color)
  final TipoAusenciaEntity? tipoAusencia;

  /// Último día de la ausencia
  DateTime? get hasta => ausencia?.fechaFin;

  bool get esAusencia => tipo == TipoSituacion.ausente || tipo == TipoSituacion.pendiente;

  /// Texto corto: "Disponible", "Baja Médica", "Vacaciones (pendiente)", "Inactivo"
  String get etiqueta {
    switch (tipo) {
      case TipoSituacion.disponible:
        return 'Disponible';
      case TipoSituacion.inactivo:
        return 'Inactivo';
      case TipoSituacion.ausente:
        return tipoAusencia?.nombre ?? 'Ausente';
      case TipoSituacion.pendiente:
        return '${tipoAusencia?.nombre ?? 'Ausencia'} (pendiente)';
    }
  }

  /// Situación de cada persona (id → situación)
  static Map<String, SituacionPersonal> calcularTodas(
    List<PersonalEntity> personal,
    List<AusenciaEntity> vigentes,
    Map<String, TipoAusenciaEntity> tipos,
  ) {
    return <String, SituacionPersonal>{
      for (final PersonalEntity p in personal) p.id: SituacionPersonal.calcular(p, vigentes, tipos),
    };
  }

  /// Días hasta el fin de contrato (negativo = vencido); null si no tiene fecha
  static int? diasHastaFinContrato(PersonalEntity persona, DateTime hoy) {
    final DateTime? fin = persona.fechaFinContrato;
    if (fin == null) {
      return null;
    }
    final DateTime a = DateTime(hoy.year, hoy.month, hoy.day);
    final DateTime b = DateTime(fin.year, fin.month, fin.day);
    return b.difference(a).inDays;
  }

  /// Días de antelación con los que se avisa del fin de contrato
  static const int diasAvisoContrato = 30;

  /// true si el contrato vence en los próximos [diasAvisoContrato] días o ya venció (y sigue activo)
  static bool contratoPorVencer(PersonalEntity persona, DateTime hoy) {
    final int? dias = diasHastaFinContrato(persona, hoy);
    return persona.activo && dias != null && dias <= diasAvisoContrato;
  }
}
