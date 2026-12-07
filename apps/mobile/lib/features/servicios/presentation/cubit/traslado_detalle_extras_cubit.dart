import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../domain/repositories/traslado_catalogos_repository.dart';

/// Datos complementarios del detalle que no vienen en el traslado:
/// centros de origen/destino (dirección real para navegar) y tipo de ambulancia
class TrasladoDetalleExtrasState extends Equatable {
  const TrasladoDetalleExtrasState({this.centroOrigen, this.centroDestino, this.tipoAmbulancia});

  final CentroHospitalarioEntity? centroOrigen;
  final CentroHospitalarioEntity? centroDestino;

  /// Nombre del tipo de ambulancia (p. ej. "Colectiva")
  final String? tipoAmbulancia;

  @override
  List<Object?> get props => <Object?>[centroOrigen, centroDestino, tipoAmbulancia];
}

/// Resuelve los extras en segundo plano. Si falla (sin cobertura), el detalle
/// sigue funcionando con los datos del traslado.
class TrasladoDetalleExtrasCubit extends Cubit<TrasladoDetalleExtrasState> {
  TrasladoDetalleExtrasCubit(this._repository) : super(const TrasladoDetalleExtrasState());

  final TrasladoCatalogosRepository _repository;

  static const String _tipoCentro = 'centro_hospitalario';

  /// Clave de lo último cargado, para no repetir consultas en cada refresco
  String? _clave;

  Future<void> cargar(TrasladoEntity t) async {
    final String clave = '${t.tipoOrigen}|${t.origen}|${t.tipoDestino}|${t.destino}|${t.idTipoAmbulancia}';
    if (clave == _clave) return;
    _clave = clave;

    try {
      final bool hayCentro = t.tipoOrigen == _tipoCentro || t.tipoDestino == _tipoCentro;
      final List<CentroHospitalarioEntity> centros =
          hayCentro ? await _repository.getCentrosHospitalarios() : <CentroHospitalarioEntity>[];
      final String? idTipo = t.idTipoAmbulancia;
      final TipoVehiculoEntity? tipo =
          (idTipo != null && idTipo.isNotEmpty) ? await _repository.getTipoVehiculo(idTipo) : null;

      if (isClosed) return;
      emit(TrasladoDetalleExtrasState(
        centroOrigen: t.tipoOrigen == _tipoCentro ? buscarCentro(centros, t.origen) : null,
        centroDestino: t.tipoDestino == _tipoCentro ? buscarCentro(centros, t.destino) : null,
        tipoAmbulancia: tipo?.nombre,
      ));
    } catch (e) {
      _clave = null; // Se reintentará en el siguiente refresco
      debugPrint('⚠️ [TrasladoDetalleExtrasCubit] No se pudieron cargar los extras: $e');
    }
  }

  /// El traslado guarda el NOMBRE del centro (o, en datos antiguos, su ID)
  @visibleForTesting
  static CentroHospitalarioEntity? buscarCentro(List<CentroHospitalarioEntity> centros, String? valor) {
    if (valor == null || valor.trim().isEmpty) return null;
    final String buscado = valor.trim().toUpperCase();
    for (final CentroHospitalarioEntity c in centros) {
      if (c.id == valor || c.nombre.trim().toUpperCase() == buscado) return c;
    }
    return null;
  }
}
