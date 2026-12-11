import 'package:equatable/equatable.dart';

/// Quién responde la encuesta de satisfacción
enum RespondidaPor {
  paciente('paciente', 'Paciente'),
  acompanante('acompanante', 'Acompañante');

  const RespondidaPor(this.valor, this.label);

  /// Valor guardado en `encuestas_satisfaccion.respondida_por`
  final String valor;
  final String label;

  static RespondidaPor? fromValor(String? valor) {
    for (final RespondidaPor r in RespondidaPor.values) {
      if (r.valor == valor) {
        return r;
      }
    }
    return null;
  }
}

/// Encuesta de satisfacción del paciente registrada al final de un traslado
/// (tabla `encuestas_satisfaccion`, una por traslado).
class EncuestaSatisfaccionEntity extends Equatable {
  const EncuestaSatisfaccionEntity({
    required this.id,
    required this.trasladoId,
    required this.fechaServicio,
    required this.rechazada,
    this.vehiculoId,
    this.respondidaPor,
    this.puntualidad,
    this.trato,
    this.confort,
    this.limpieza,
    this.valoracionGlobal,
    this.recomendacion,
    this.comentario,
    this.createdAt,
  });

  final String id;
  final String trasladoId;
  final String? vehiculoId;
  final DateTime fechaServicio;

  /// El paciente/acompañante no quiso responder (sin puntuaciones)
  final bool rechazada;
  final RespondidaPor? respondidaPor;

  /// Puntuaciones 1-5
  final int? puntualidad;
  final int? trato;
  final int? confort;
  final int? limpieza;
  final int? valoracionGlobal;

  /// "¿Nos recomendaría?" 0-10 (NPS)
  final int? recomendacion;
  final String? comentario;
  final DateTime? createdAt;

  @override
  List<Object?> get props => <Object?>[
    id,
    trasladoId,
    vehiculoId,
    fechaServicio,
    rechazada,
    respondidaPor,
    puntualidad,
    trato,
    confort,
    limpieza,
    valoracionGlobal,
    recomendacion,
    comentario,
    createdAt,
  ];
}

/// Datos de una encuesta nueva (se envían a `fn_registrar_encuesta_satisfaccion`)
class NuevaEncuestaSatisfaccion extends Equatable {
  const NuevaEncuestaSatisfaccion({
    required this.trasladoId,
    required this.respondidaPor,
    required this.puntualidad,
    required this.trato,
    required this.confort,
    required this.limpieza,
    required this.valoracionGlobal,
    required this.recomendacion,
    this.comentario,
  }) : rechazada = false;

  /// "No quiere responder": se registra sin puntuaciones para la tasa de respuesta
  const NuevaEncuestaSatisfaccion.rechazada(this.trasladoId)
    : rechazada = true,
      respondidaPor = null,
      puntualidad = null,
      trato = null,
      confort = null,
      limpieza = null,
      valoracionGlobal = null,
      recomendacion = null,
      comentario = null;

  final String trasladoId;
  final bool rechazada;
  final RespondidaPor? respondidaPor;
  final int? puntualidad;
  final int? trato;
  final int? confort;
  final int? limpieza;
  final int? valoracionGlobal;
  final int? recomendacion;
  final String? comentario;

  /// Parámetros de la RPC
  Map<String, dynamic> toRpcParams() {
    final String? texto = comentario?.trim();
    return <String, dynamic>{
      'p_traslado_id': trasladoId,
      'p_rechazada': rechazada,
      'p_respondida_por': respondidaPor?.valor,
      'p_puntualidad': puntualidad,
      'p_trato': trato,
      'p_confort': confort,
      'p_limpieza': limpieza,
      'p_valoracion_global': valoracionGlobal,
      'p_recomendacion': recomendacion,
      'p_comentario': (texto == null || texto.isEmpty) ? null : texto,
    };
  }

  @override
  List<Object?> get props => <Object?>[
    trasladoId,
    rechazada,
    respondidaPor,
    puntualidad,
    trato,
    confort,
    limpieza,
    valoracionGlobal,
    recomendacion,
    comentario,
  ];
}
