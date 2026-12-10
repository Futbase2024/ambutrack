import 'package:equatable/equatable.dart';

/// Origen de una solicitud de días
enum TipoSolicitudPersonal {
  vacaciones('vacaciones'),
  ausencia('ausencia');

  const TipoSolicitudPersonal(this.valor);

  /// Valor que usan las RPC `fn_jp_*`
  final String valor;

  static TipoSolicitudPersonal desde(String? valor) =>
      valor == 'vacaciones' ? TipoSolicitudPersonal.vacaciones : TipoSolicitudPersonal.ausencia;
}

/// Estado de una solicitud (en minúsculas, igual para vacaciones y ausencias)
enum EstadoSolicitudPersonal {
  pendiente('pendiente'),
  aprobada('aprobada'),
  rechazada('rechazada');

  const EstadoSolicitudPersonal(this.valor);

  final String valor;

  static EstadoSolicitudPersonal desde(String? valor) => EstadoSolicitudPersonal.values.firstWhere(
        (EstadoSolicitudPersonal e) => e.valor == valor?.toLowerCase(),
        orElse: () => EstadoSolicitudPersonal.pendiente,
      );
}

/// Solicitud de vacaciones o ausencia vista por el jefe de personal
class SolicitudPersonalEntity extends Equatable {
  const SolicitudPersonalEntity({
    required this.tipo,
    required this.id,
    required this.personalId,
    required this.personalNombre,
    required this.motivoNombre,
    required this.fechaInicio,
    required this.fechaFin,
    required this.estado,
    this.categoria,
    this.dias,
    this.motivo,
    this.observaciones,
    this.tieneDocumento = false,
    this.esPropia = false,
    this.solicitadaAt,
    this.resueltaAt,
    this.saldoDisponible,
    this.avisoCobertura,
    this.documentoRef,
  });

  final TipoSolicitudPersonal tipo;
  final String id;
  final String personalId;
  final String personalNombre;
  final String? categoria;

  /// "Vacaciones" o el nombre del tipo de ausencia
  final String motivoNombre;
  final DateTime fechaInicio;
  final DateTime fechaFin;

  /// Días computables (laborables o naturales según el motivo)
  final int? dias;
  final EstadoSolicitudPersonal estado;
  final String? motivo;
  final String? observaciones;
  final bool tieneDocumento;

  /// Solicitud del propio jefe (se puede aprobar igualmente)
  final bool esPropia;
  final DateTime? solicitadaAt;
  final DateTime? resueltaAt;

  /// Días que le quedan del motivo en el año (null = sin cupo)
  final int? saldoDisponible;

  /// "Deja 1 hueco el 23/12 turno noche" (solo pendientes)
  final String? avisoCobertura;

  /// Ruta o URL del justificante en Storage
  final String? documentoRef;

  @override
  List<Object?> get props => <Object?>[tipo, id, estado, resueltaAt, esPropia];
}
