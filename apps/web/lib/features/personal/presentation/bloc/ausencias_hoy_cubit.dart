import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/ausencia_repository.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/tipo_ausencia_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ausencias que cubren hoy, para calcular la situación de cada persona en la rejilla
class AusenciasHoyState extends Equatable {
  const AusenciasHoyState({
    this.cargado = false,
    this.vigentes = const <AusenciaEntity>[],
    this.tipos = const <String, TipoAusenciaEntity>{},
  });

  /// false hasta la primera carga (la columna muestra solo activo/inactivo)
  final bool cargado;
  final List<AusenciaEntity> vigentes;

  /// id → motivo de ausencia
  final Map<String, TipoAusenciaEntity> tipos;

  @override
  List<Object?> get props => <Object?>[cargado, vigentes, tipos];
}

/// Carga las ausencias pendientes o aprobadas de hoy y los motivos
class AusenciasHoyCubit extends Cubit<AusenciasHoyState> {
  AusenciasHoyCubit(this._ausencias, this._tipos) : super(const AusenciasHoyState());

  final AusenciaRepository _ausencias;
  final TipoAusenciaRepository _tipos;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait(<Future<Object>>[
        _ausencias.getVigentesEn(DateTime.now()),
        _tipos.getAll(),
      ]);
      if (isClosed) {
        return;
      }
      emit(
        AusenciasHoyState(
          cargado: true,
          vigentes: r[0] as List<AusenciaEntity>,
          tipos: <String, TipoAusenciaEntity>{
            for (final TipoAusenciaEntity t in r[1] as List<TipoAusenciaEntity>) t.id: t,
          },
        ),
      );
    } catch (e) {
      debugPrint('❌ AusenciasHoyCubit: error al cargar las ausencias de hoy: $e');
      if (!isClosed) {
        emit(const AusenciasHoyState(cargado: true));
      }
    }
  }
}
