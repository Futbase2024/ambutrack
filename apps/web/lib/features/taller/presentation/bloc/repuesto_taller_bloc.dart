import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/repuesto_taller_repository.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_event.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// BLoC del catálogo de repuestos del taller.
///
/// Se registra a mano en `initializeDependencies()` (sin build_runner).
class RepuestoTallerBloc extends Bloc<RepuestoTallerEvent, RepuestoTallerState> {
  RepuestoTallerBloc(this._repository) : super(const RepuestoTallerInitial()) {
    on<RepuestoTallerLoadRequested>(_onLoad);
    on<RepuestoTallerCreateRequested>(
      (RepuestoTallerCreateRequested e, Emitter<RepuestoTallerState> emit) =>
          _mutate(emit, 'crear', () => _repository.create(e.repuesto)),
    );
    on<RepuestoTallerUpdateRequested>(
      (RepuestoTallerUpdateRequested e, Emitter<RepuestoTallerState> emit) =>
          _mutate(emit, 'actualizar', () => _repository.update(e.repuesto)),
    );
    on<RepuestoTallerDeleteRequested>(
      (RepuestoTallerDeleteRequested e, Emitter<RepuestoTallerState> emit) =>
          _mutate(emit, 'eliminar', () => _repository.delete(e.id)),
    );
  }

  final RepuestoTallerRepository _repository;

  Future<void> _onLoad(RepuestoTallerLoadRequested event, Emitter<RepuestoTallerState> emit) async {
    debugPrint('🔧 RepuestoTallerBloc: cargando catálogo');
    emit(const RepuestoTallerLoading());
    final Either<Exception, List<RepuestoTallerEntity>> result = await _repository.getAll();
    result.fold(
      (Exception e) => emit(RepuestoTallerError(message: e.toString())),
      (List<RepuestoTallerEntity> repuestos) {
        debugPrint('✅ RepuestoTallerBloc: ${repuestos.length} repuestos');
        emit(RepuestoTallerLoaded(repuestos: repuestos));
      },
    );
  }

  /// Ejecuta una escritura y, si va bien, recarga el catálogo
  Future<void> _mutate<T>(
    Emitter<RepuestoTallerState> emit,
    String accion,
    Future<Either<Exception, T>> Function() op,
  ) async {
    debugPrint('🔧 RepuestoTallerBloc: $accion repuesto');
    emit(const RepuestoTallerLoading());
    final Either<Exception, T> result = await op();
    result.fold(
      (Exception e) => emit(RepuestoTallerError(message: e.toString())),
      (T _) {
        if (!isClosed) {
          add(const RepuestoTallerLoadRequested());
        }
      },
    );
  }
}
