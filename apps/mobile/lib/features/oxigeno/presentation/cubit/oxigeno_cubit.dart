import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/oxigeno_repository.dart';

/// Estado de la pantalla de oxígeno
class OxigenoState extends Equatable {
  const OxigenoState({
    this.cargando = true,
    this.error,
    this.botellas = const <BotellaOxigenoEntity>[],
    this.niveles = const <String, int>{},
    this.guardando = false,
  });

  final bool cargando;
  final String? error;
  final List<BotellaOxigenoEntity> botellas;

  /// Niveles nuevos sin guardar, por [BotellaOxigenoEntity.clave]
  final Map<String, int> niveles;
  final bool guardando;

  /// Nivel que se muestra: el editado o el último guardado
  int? nivelDe(BotellaOxigenoEntity b) => niveles[b.clave] ?? b.nivelPct;

  OxigenoState copyWith({
    bool? cargando,
    String? error,
    List<BotellaOxigenoEntity>? botellas,
    Map<String, int>? niveles,
    bool? guardando,
  }) => OxigenoState(
    cargando: cargando ?? this.cargando,
    error: error,
    botellas: botellas ?? this.botellas,
    niveles: niveles ?? this.niveles,
    guardando: guardando ?? this.guardando,
  );

  @override
  List<Object?> get props => <Object?>[cargando, error, botellas, niveles, guardando];
}

/// Resultado de guardar: [resultado] si fue bien, [error] si no
typedef GuardadoOxigeno = ({ResultadoLecturasOxigeno? resultado, String? error});

/// Lectura del nivel de las botellas de oxígeno del vehículo
class OxigenoCubit extends Cubit<OxigenoState> {
  OxigenoCubit(this._repository, {required this.vehiculoId}) : super(const OxigenoState());

  final OxigenoRepository _repository;
  final String vehiculoId;

  /// Paso del selector de nivel (sin decimales)
  static const int paso = 5;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final List<BotellaOxigenoEntity> botellas = await _repository.getBotellas(vehiculoId);
      emit(state.copyWith(cargando: false, botellas: botellas));
    } catch (e) {
      debugPrint('❌ [OxigenoCubit] $e');
      emit(state.copyWith(cargando: false, error: ErrorMapper.mensaje(e, accion: 'cargar las botellas de oxígeno')));
    }
  }

  /// Fija el nivel (redondeado al paso, entre 0 y 100) de una botella
  void fijarNivel(BotellaOxigenoEntity botella, num nivel) {
    final int n = ((nivel / paso).round() * paso).clamp(0, 100);
    emit(state.copyWith(niveles: <String, int>{...state.niveles, botella.clave: n}));
  }

  /// Guarda los niveles editados. Si fue bien, recarga las botellas
  Future<GuardadoOxigeno> guardar() async {
    if (state.niveles.isEmpty || state.guardando) {
      return (resultado: null, error: 'Indica el nivel de al menos una botella.');
    }
    final List<LecturaOxigeno> lecturas = <LecturaOxigeno>[
      for (final BotellaOxigenoEntity b in state.botellas)
        if (state.niveles[b.clave] case final int n)
          LecturaOxigeno(stockVehiculoId: b.stockVehiculoId, posicion: b.posicion, nivelPct: n),
    ];
    emit(state.copyWith(guardando: true));
    try {
      final ResultadoLecturasOxigeno r = await _repository.registrar(vehiculoId: vehiculoId, lecturas: lecturas);
      emit(state.copyWith(guardando: false, niveles: const <String, int>{}));
      await cargar();
      return (resultado: r, error: null);
    } catch (e) {
      debugPrint('❌ [OxigenoCubit] guardar: $e');
      emit(state.copyWith(guardando: false));
      return (resultado: null, error: ErrorMapper.mensaje(e, accion: 'guardar los niveles'));
    }
  }
}
