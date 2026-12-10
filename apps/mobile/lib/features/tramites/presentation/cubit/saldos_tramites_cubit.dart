import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/saldos_ausencia_repository.dart';
import '../../domain/services/calendario_laboral.dart';

/// Saldos anuales por motivo + calendario laboral de la empresa
class SaldosTramitesCubit extends Cubit<SaldosTramitesState> {
  SaldosTramitesCubit(this._repository) : super(const SaldosTramitesCargando());

  final SaldosAusenciaRepository _repository;

  Future<void> cargar() async {
    try {
      final (List<SaldoAusenciaEntity> saldos, List<ExcepcionFestivoEntity> festivos) = await (
        _repository.getSaldos(),
        _repository.getFestivos().catchError((Object e) {
          debugPrint('⚠️ SaldosTramitesCubit: sin festivos ($e)');
          return const <ExcepcionFestivoEntity>[];
        }),
      ).wait;
      if (isClosed) return;
      emit(SaldosTramitesCargado(saldos: saldos, calendario: CalendarioLaboral(festivos)));
    } catch (e) {
      debugPrint('❌ SaldosTramitesCubit: $e');
      if (isClosed) return;
      emit(SaldosTramitesError(ErrorMapper.mensaje(e)));
    }
  }
}

sealed class SaldosTramitesState extends Equatable {
  const SaldosTramitesState();

  /// Calendario disponible en cualquier estado (vacío si no ha cargado)
  CalendarioLaboral get calendario => CalendarioLaboral.vacio();

  /// Saldo de vacaciones, si la empresa tiene cupo configurado
  SaldoAusenciaEntity? get vacaciones => null;

  /// Saldo de un motivo de ausencia, si tiene cupo
  SaldoAusenciaEntity? saldoDe(String idTipoAusencia) => null;

  /// Cómputo de las vacaciones de la empresa (laborables si no hay cupo configurado)
  ComputoDias get computoVacaciones => vacaciones?.computoDias ?? ComputoDias.laborables;

  @override
  List<Object?> get props => <Object?>[];
}

final class SaldosTramitesCargando extends SaldosTramitesState {
  const SaldosTramitesCargando();
}

final class SaldosTramitesError extends SaldosTramitesState {
  const SaldosTramitesError(this.mensaje);

  final String mensaje;

  @override
  List<Object?> get props => <Object?>[mensaje];
}

final class SaldosTramitesCargado extends SaldosTramitesState {
  const SaldosTramitesCargado({required this.saldos, required CalendarioLaboral calendario}) : _calendario = calendario;

  final List<SaldoAusenciaEntity> saldos;
  final CalendarioLaboral _calendario;

  @override
  CalendarioLaboral get calendario => _calendario;

  @override
  SaldoAusenciaEntity? get vacaciones {
    for (final SaldoAusenciaEntity s in saldos) {
      if (s.esVacaciones) return s;
    }
    return null;
  }

  @override
  SaldoAusenciaEntity? saldoDe(String idTipoAusencia) {
    for (final SaldoAusenciaEntity s in saldos) {
      if (s.idTipoAusencia == idTipoAusencia) return s;
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[saldos, _calendario];
}
