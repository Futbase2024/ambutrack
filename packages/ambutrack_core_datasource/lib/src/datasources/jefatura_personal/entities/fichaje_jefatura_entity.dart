import 'package:equatable/equatable.dart';

/// Fichaje que requiere actuación de jefatura
enum TipoFichajeJefatura {
  /// Jornada abierta después de la hora prevista de fin
  sinCerrar('sin_cerrar'),

  /// Inicio de turno fuera de base pendiente de validar
  fueraBase('fuera_base');

  const TipoFichajeJefatura(this.valor);

  final String valor;

  static TipoFichajeJefatura desde(String? valor) =>
      valor == 'fuera_base' ? TipoFichajeJefatura.fueraBase : TipoFichajeJefatura.sinCerrar;
}

/// Acción de jefatura sobre un fichaje
enum AccionFichajeJefatura {
  aprobar('aprobar'),
  rechazar('rechazar'),
  cerrar('cerrar');

  const AccionFichajeJefatura(this.valor);

  final String valor;
}

/// Inicio de turno pendiente de validar o jornada sin cerrar (RPC `fn_jp_fichajes`)
class FichajeJefaturaEntity extends Equatable {
  const FichajeJefaturaEntity({
    required this.id,
    required this.tipo,
    required this.personalId,
    required this.inicioAt,
    this.personalNombre,
    this.vehiculoMatricula,
    this.finPrevisto,
    this.minutosExceso,
    this.motivoFueraBase,
    this.distanciaBaseM,
    this.esPropio = false,
  });

  /// Id del inicio de turno
  final String id;
  final TipoFichajeJefatura tipo;
  final String personalId;
  final String? personalNombre;
  final String? vehiculoMatricula;
  final DateTime inicioAt;
  final DateTime? finPrevisto;
  final int? minutosExceso;
  final String? motivoFueraBase;
  final int? distanciaBaseM;

  /// Fichaje del propio jefe: no puede corregirlo
  final bool esPropio;

  @override
  List<Object?> get props => <Object?>[id, tipo, minutosExceso, esPropio];
}
