import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/encuesta_satisfaccion_repository.dart';

/// Aspectos puntuados de 1 a 5
enum AspectoEncuesta {
  puntualidad('Puntualidad', '¿Llegamos a tiempo?'),
  trato('Trato del personal', '¿Cómo le hemos tratado?'),
  confort('Confort del viaje', '¿Ha ido cómodo?'),
  limpieza('Limpieza del vehículo', '¿Estaba limpia la ambulancia?'),
  global('Valoración global', 'En general, ¿qué nota nos pone?');

  const AspectoEncuesta(this.label, this.pregunta);

  final String label;
  final String pregunta;
}

/// Formulario de la encuesta de satisfacción
class EncuestaSatisfaccionState extends Equatable {
  const EncuestaSatisfaccionState({
    this.respondidaPor = RespondidaPor.paciente,
    this.puntuaciones = const <AspectoEncuesta, int>{},
    this.recomendacion,
    this.guardando = false,
  });

  final RespondidaPor respondidaPor;

  /// Puntuación 1-5 por aspecto (sin clave = sin contestar)
  final Map<AspectoEncuesta, int> puntuaciones;

  /// "¿Nos recomendaría?" 0-10
  final int? recomendacion;
  final bool guardando;

  int? puntuacion(AspectoEncuesta a) => puntuaciones[a];

  /// Preguntas sin contestar (aspectos + recomendación)
  int get pendientes =>
      AspectoEncuesta.values.where((AspectoEncuesta a) => !puntuaciones.containsKey(a)).length +
      (recomendacion == null ? 1 : 0);

  bool get completa => pendientes == 0;

  EncuestaSatisfaccionState copyWith({
    RespondidaPor? respondidaPor,
    Map<AspectoEncuesta, int>? puntuaciones,
    int? recomendacion,
    bool? guardando,
  }) {
    return EncuestaSatisfaccionState(
      respondidaPor: respondidaPor ?? this.respondidaPor,
      puntuaciones: puntuaciones ?? this.puntuaciones,
      recomendacion: recomendacion ?? this.recomendacion,
      guardando: guardando ?? this.guardando,
    );
  }

  @override
  List<Object?> get props => <Object?>[respondidaPor, puntuaciones, recomendacion, guardando];
}

/// Resultado de guardar: la encuesta registrada o el error
typedef GuardadoEncuesta = ({EncuestaSatisfaccionEntity? encuesta, String? error});

/// Recoge la valoración del paciente o acompañante al final del traslado
class EncuestaSatisfaccionCubit extends Cubit<EncuestaSatisfaccionState> {
  EncuestaSatisfaccionCubit(this._repository, {required this.trasladoId}) : super(const EncuestaSatisfaccionState());

  final EncuestaSatisfaccionRepository _repository;
  final String trasladoId;

  void fijarRespondidaPor(RespondidaPor r) => emit(state.copyWith(respondidaPor: r));

  /// Puntuación entera de 1 a 5
  void puntuar(AspectoEncuesta aspecto, int valor) {
    if (valor < 1 || valor > 5) {
      return;
    }
    final Map<AspectoEncuesta, int> p = Map<AspectoEncuesta, int>.of(state.puntuaciones)..[aspecto] = valor;
    emit(state.copyWith(puntuaciones: p));
  }

  /// Recomendación entera de 0 a 10
  void fijarRecomendacion(int valor) {
    if (valor < 0 || valor > 10) {
      return;
    }
    emit(state.copyWith(recomendacion: valor));
  }

  Future<GuardadoEncuesta> guardar({String? comentario}) async {
    if (!state.completa) {
      return (encuesta: null, error: 'Faltan ${state.pendientes} pregunta(s) por contestar.');
    }
    final Map<AspectoEncuesta, int> p = state.puntuaciones;
    return _enviar(
      NuevaEncuestaSatisfaccion(
        trasladoId: trasladoId,
        respondidaPor: state.respondidaPor,
        puntualidad: p[AspectoEncuesta.puntualidad],
        trato: p[AspectoEncuesta.trato],
        confort: p[AspectoEncuesta.confort],
        limpieza: p[AspectoEncuesta.limpieza],
        valoracionGlobal: p[AspectoEncuesta.global],
        recomendacion: state.recomendacion,
        comentario: comentario,
      ),
    );
  }

  /// "No quiere responder": cuenta para la tasa de respuesta
  Future<GuardadoEncuesta> rechazar() => _enviar(NuevaEncuestaSatisfaccion.rechazada(trasladoId));

  Future<GuardadoEncuesta> _enviar(NuevaEncuestaSatisfaccion encuesta) async {
    if (state.guardando) {
      return (encuesta: null, error: 'Ya se está guardando la encuesta.');
    }
    emit(state.copyWith(guardando: true));
    try {
      final EncuestaSatisfaccionEntity e = await _repository.registrar(encuesta);
      emit(state.copyWith(guardando: false));
      return (encuesta: e, error: null);
    } catch (e) {
      debugPrint('❌ EncuestaSatisfaccionCubit: $e');
      emit(state.copyWith(guardando: false));
      return (encuesta: null, error: e.toString());
    }
  }
}
