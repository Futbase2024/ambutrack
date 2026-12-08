import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/historial/evento_historial.dart';
import '../../../domain/historial/historial_eventos_builder.dart';
import '../../../domain/repositories/checklist_vehiculo_repository.dart';
import '../../../domain/repositories/incidencias_repository.dart';
import '../../../domain/repositories/itv_revisiones_repository.dart';

/// Estado del historial del vehículo.
sealed class HistorialVehiculoState extends Equatable {
  const HistorialVehiculoState();

  @override
  List<Object?> get props => <Object?>[];
}

class HistorialVehiculoCargando extends HistorialVehiculoState {
  const HistorialVehiculoCargando();
}

class HistorialVehiculoCargado extends HistorialVehiculoState {
  const HistorialVehiculoCargado(this.eventos);

  final List<EventoHistorial> eventos;

  @override
  List<Object?> get props => <Object?>[eventos];
}

class HistorialVehiculoError extends HistorialVehiculoState {
  const HistorialVehiculoError(this.mensaje);

  final String mensaje;

  @override
  List<Object?> get props => <Object?>[mensaje];
}

/// Carga checklists, averías e ITV/revisiones del vehículo en paralelo.
///
/// Si falla una sola fuente se muestra el resto; solo es error si fallan todas.
class HistorialVehiculoCubit extends Cubit<HistorialVehiculoState> {
  HistorialVehiculoCubit(this._checklists, this._incidencias, this._itv) : super(const HistorialVehiculoCargando());

  final ChecklistVehiculoRepository _checklists;
  final IncidenciasRepository _incidencias;
  final ItvRevisionesRepository _itv;

  Future<void> cargar(String vehiculoId) async {
    emit(const HistorialVehiculoCargando());
    final (
      List<ChecklistVehiculoEntity>? checklists,
      List<IncidenciaVehiculoEntity>? incidencias,
      List<ItvRevisionEntity>? itv,
    ) = await (
      _seguro('checklists', () => _checklists.getByVehiculoId(vehiculoId)),
      _seguro('averías', () => _incidencias.getByVehiculoId(vehiculoId)),
      _seguro('ITV/revisiones', () => _itv.getByVehiculo(vehiculoId)),
    ).wait;
    if (isClosed) return;

    if (checklists == null && incidencias == null && itv == null) {
      emit(const HistorialVehiculoError('No se pudo cargar el historial del vehículo'));
      return;
    }
    emit(
      HistorialVehiculoCargado(
        HistorialEventosBuilder.construir(
          checklists: checklists ?? const <ChecklistVehiculoEntity>[],
          incidencias: incidencias ?? const <IncidenciaVehiculoEntity>[],
          itvRevisiones: itv ?? const <ItvRevisionEntity>[],
          ahora: DateTime.now(),
        ),
      ),
    );
  }

  /// Devuelve null (y lo registra) si la consulta falla.
  Future<List<T>?> _seguro<T>(String fuente, Future<List<T>> Function() consulta) async {
    try {
      return await consulta();
    } catch (e) {
      debugPrint('⚠️ [HistorialVehiculoCubit] Error cargando $fuente: $e');
      return null;
    }
  }
}
