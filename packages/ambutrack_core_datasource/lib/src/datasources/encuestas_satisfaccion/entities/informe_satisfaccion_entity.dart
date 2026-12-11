import 'package:equatable/equatable.dart';

import 'encuesta_satisfaccion_entity.dart';

/// Net Promoter Score: % promotores (9-10) − % detractores (0-6). Null sin respuestas.
double? calcularNps({required int promotores, required int detractores, required int respuestas}) {
  if (respuestas <= 0) {
    return null;
  }
  return (promotores - detractores) * 100 / respuestas;
}

/// Porcentaje [parte] / [total]; null si no hay total
double? calcularPorcentaje(int parte, int total) => total <= 0 ? null : parte * 100 / total;

/// Indicadores globales del informe de satisfacción
class ResumenSatisfaccion extends Equatable {
  const ResumenSatisfaccion({
    this.trasladosFinalizados = 0,
    this.encuestas = 0,
    this.rechazadas = 0,
    this.mediaGlobal,
    this.mediaPuntualidad,
    this.mediaTrato,
    this.mediaConfort,
    this.mediaLimpieza,
    this.promotores = 0,
    this.pasivos = 0,
    this.detractores = 0,
    this.respondidasPaciente = 0,
    this.respondidasAcompanante = 0,
  });

  final int trasladosFinalizados;

  /// Encuestas respondidas (sin contar las rechazadas)
  final int encuestas;
  final int rechazadas;
  final double? mediaGlobal;
  final double? mediaPuntualidad;
  final double? mediaTrato;
  final double? mediaConfort;
  final double? mediaLimpieza;
  final int promotores;
  final int pasivos;
  final int detractores;
  final int respondidasPaciente;
  final int respondidasAcompanante;

  /// Encuestas respondidas sobre traslados finalizados del periodo (%)
  double? get tasaRespuesta => calcularPorcentaje(encuestas, trasladosFinalizados);

  double? get nps => calcularNps(promotores: promotores, detractores: detractores, respuestas: encuestas);

  @override
  List<Object?> get props => <Object?>[
    trasladosFinalizados,
    encuestas,
    rechazadas,
    mediaGlobal,
    mediaPuntualidad,
    mediaTrato,
    mediaConfort,
    mediaLimpieza,
    promotores,
    pasivos,
    detractores,
    respondidasPaciente,
    respondidasAcompanante,
  ];
}

/// Fila de desglose (por mes o por vehículo)
class GrupoSatisfaccion extends Equatable {
  const GrupoSatisfaccion({
    required this.clave,
    required this.etiqueta,
    this.finalizados = 0,
    this.encuestas = 0,
    this.rechazadas = 0,
    this.mediaGlobal,
    this.mediaPuntualidad,
    this.mediaTrato,
    this.mediaConfort,
    this.mediaLimpieza,
    this.promotores = 0,
    this.detractores = 0,
  });

  /// Mes `YYYY-MM` o id del vehículo
  final String clave;

  /// Texto visible (mes o matrícula)
  final String etiqueta;
  final int finalizados;
  final int encuestas;
  final int rechazadas;
  final double? mediaGlobal;
  final double? mediaPuntualidad;
  final double? mediaTrato;
  final double? mediaConfort;
  final double? mediaLimpieza;
  final int promotores;
  final int detractores;

  double? get tasaRespuesta => calcularPorcentaje(encuestas, finalizados);

  double? get nps => calcularNps(promotores: promotores, detractores: detractores, respuestas: encuestas);

  @override
  List<Object?> get props => <Object?>[
    clave,
    etiqueta,
    finalizados,
    encuestas,
    rechazadas,
    mediaGlobal,
    mediaPuntualidad,
    mediaTrato,
    mediaConfort,
    mediaLimpieza,
    promotores,
    detractores,
  ];
}

/// Comentario libre de una encuesta
class ComentarioSatisfaccion extends Equatable {
  const ComentarioSatisfaccion({
    required this.id,
    required this.comentario,
    this.fechaServicio,
    this.matricula,
    this.valoracionGlobal,
    this.recomendacion,
    this.respondidaPor,
    this.createdAt,
  });

  final String id;
  final String comentario;
  final DateTime? fechaServicio;
  final String? matricula;
  final int? valoracionGlobal;
  final int? recomendacion;
  final RespondidaPor? respondidaPor;
  final DateTime? createdAt;

  @override
  List<Object?> get props => <Object?>[
    id,
    comentario,
    fechaServicio,
    matricula,
    valoracionGlobal,
    recomendacion,
    respondidaPor,
    createdAt,
  ];
}

/// Resultado de `fn_informe_satisfaccion`
class InformeSatisfaccionEntity extends Equatable {
  const InformeSatisfaccionEntity({
    required this.resumen,
    this.porMes = const <GrupoSatisfaccion>[],
    this.porVehiculo = const <GrupoSatisfaccion>[],
    this.comentarios = const <ComentarioSatisfaccion>[],
  });

  final ResumenSatisfaccion resumen;
  final List<GrupoSatisfaccion> porMes;
  final List<GrupoSatisfaccion> porVehiculo;
  final List<ComentarioSatisfaccion> comentarios;

  @override
  List<Object?> get props => <Object?>[resumen, porMes, porVehiculo, comentarios];
}
