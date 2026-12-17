import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/taller_repository.dart';
import '../utils/taller_formato.dart';

class TallerNuevaOrdenState extends Equatable {
  const TallerNuevaOrdenState({
    this.carga = CargaJefatura.cargando,
    this.talleres = const <TallerEntity>[],
    this.mecanicos = const <MecanicoTallerEntity>[],
    this.guardando = false,
    this.error,
  });

  final CargaJefatura carga;
  final List<TallerEntity> talleres;
  final List<MecanicoTallerEntity> mecanicos;
  final bool guardando;
  final String? error;

  TallerNuevaOrdenState copyWith({
    CargaJefatura? carga,
    List<TallerEntity>? talleres,
    List<MecanicoTallerEntity>? mecanicos,
    bool? guardando,
    String? error,
  }) {
    return TallerNuevaOrdenState(
      carga: carga ?? this.carga,
      talleres: talleres ?? this.talleres,
      mecanicos: mecanicos ?? this.mecanicos,
      guardando: guardando ?? this.guardando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, talleres, mecanicos, guardando, error];
}

/// Alta de una orden de reparación a partir de una avería
class TallerNuevaOrdenCubit extends Cubit<TallerNuevaOrdenState> {
  TallerNuevaOrdenCubit(this._repo) : super(const TallerNuevaOrdenState());

  final TallerRepository _repo;

  Future<void> cargar() async {
    try {
      final List<TallerEntity> talleres = await _repo.getTalleres();
      final List<MecanicoTallerEntity> mecanicos = await _repo.getMecanicos();
      emit(TallerNuevaOrdenState(carga: CargaJefatura.listo, talleres: talleres, mecanicos: mecanicos));
    } catch (e) {
      debugPrint('❌ [TallerNuevaOrdenCubit] Error al cargar: $e');
      emit(const TallerNuevaOrdenState(carga: CargaJefatura.error, error: 'No se han podido cargar los datos.'));
    }
  }

  /// Crea la orden de [averia]. Devuelve la orden creada o null si falla
  Future<OrdenReparacionEntity?> crear({
    required IncidenciaVehiculoEntity averia,
    required PrioridadOrdenReparacion prioridad,
    required String diagnostico,
    String? tallerId,
    MecanicoTallerEntity? mecanico,
  }) async {
    emit(state.copyWith(guardando: true));
    final DateTime ahora = DateTime.now();
    try {
      final OrdenReparacionEntity creada = await _repo.crearOrden(
        OrdenReparacionEntity(
          id: const Uuid().v4(),
          empresaId: averia.empresaId,
          vehiculoId: averia.vehiculoId,
          tallerId: tallerId,
          incidenciaId: averia.id,
          prioridad: prioridad,
          diagnostico: diagnostico.trim(),
          kilometrajeEntrada: averia.kilometrajeReporte?.round(),
          mecanicoAsignado: mecanico?.id,
          mecanicoNombre: mecanico?.nombre,
          fechaEntrada: ahora,
          createdAt: ahora,
        ),
      );
      emit(state.copyWith(guardando: false));
      return creada;
    } catch (e) {
      debugPrint('❌ [TallerNuevaOrdenCubit] Error al crear: $e');
      emit(state.copyWith(guardando: false, error: mensajeErrorTaller(e, 'No se ha podido crear la orden.')));
      return null;
    }
  }
}
