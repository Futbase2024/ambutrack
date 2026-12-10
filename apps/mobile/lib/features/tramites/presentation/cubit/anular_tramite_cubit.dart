import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/ausencias_repository.dart';
import '../../domain/repositories/vacaciones_repository.dart';

/// Anula (estado 'cancelada') una solicitud pendiente del propio trabajador.
/// La BD solo lo permite si la solicitud sigue pendiente y avisa a coordinación.
class AnularTramiteCubit extends Cubit<AnularTramiteState> {
  AnularTramiteCubit(this._vacaciones, this._ausencias) : super(const AnularTramiteState());

  final VacacionesRepository _vacaciones;
  final AusenciasRepository _ausencias;

  Future<void> anularVacacion(VacacionesEntity vacacion) =>
      _anular(() => _vacaciones.update(vacacion.copyWith(estado: 'cancelada')));

  Future<void> anularAusencia(AusenciaEntity ausencia) =>
      _anular(() => _ausencias.update(ausencia.copyWith(estado: EstadoAusencia.cancelada)));

  Future<void> _anular(Future<Object> Function() accion) async {
    if (state.estado == AnularTramiteEstado.anulando) return;
    emit(const AnularTramiteState(estado: AnularTramiteEstado.anulando));
    try {
      await accion();
      debugPrint('✅ AnularTramiteCubit: solicitud anulada');
      if (!isClosed) emit(const AnularTramiteState(estado: AnularTramiteEstado.anulado));
    } catch (e) {
      debugPrint('❌ AnularTramiteCubit: $e');
      if (!isClosed) {
        emit(AnularTramiteState(estado: AnularTramiteEstado.error, error: ErrorMapper.mensaje(e)));
      }
    }
  }
}

enum AnularTramiteEstado { inicial, anulando, anulado, error }

class AnularTramiteState extends Equatable {
  const AnularTramiteState({this.estado = AnularTramiteEstado.inicial, this.error});

  final AnularTramiteEstado estado;
  final String? error;

  @override
  List<Object?> get props => <Object?>[estado, error];
}
