import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/services/ubicacion_rapida.dart';
import '../../domain/repositories/ruta_mapa_repository.dart';
import '../../domain/ruta_compartida_conductor.dart';
import '../../domain/ruta_mapa_puntos.dart';

class RutaMapaState extends Equatable {
  const RutaMapaState({this.cargando = true, this.puntos = const <String, LatLng>{}, this.salida, this.trazado});

  final bool cargando;

  /// Punto de cada parada (clave de [RutaMapaPuntos.clave]); las no ubicadas no están
  final Map<String, LatLng> puntos;

  /// Posición actual de la ambulancia (null = sin GPS)
  final LatLng? salida;

  /// Recorrido por carretera de lo que queda (null = se unen los puntos en recto)
  final List<LatLng>? trazado;

  RutaMapaState copyWith({bool? cargando, Map<String, LatLng>? puntos, LatLng? salida, List<LatLng>? trazado}) =>
      RutaMapaState(
        cargando: cargando ?? this.cargando,
        puntos: puntos ?? this.puntos,
        salida: salida ?? this.salida,
        trazado: trazado ?? this.trazado,
      );

  @override
  List<Object?> get props => <Object?>[cargando, puntos, salida, trazado];
}

/// Mapa de la ruta compartida del conductor: ubica las paradas y traza lo que queda
class RutaMapaCubit extends Cubit<RutaMapaState> {
  RutaMapaCubit(this._repository) : super(const RutaMapaState());

  final RutaMapaRepository _repository;

  /// Paradas pendientes del último trazado, para no repetir la consulta
  String? _claveTrazado;
  Set<String> _ubicadas = <String>{};

  /// Llamar al abrir y con cada cambio de la ruta (tiempo real)
  Future<void> actualizar(RutaCompartidaConductor ruta) async {
    final Set<String> claves = ruta.paradas.map(RutaMapaPuntos.clave).toSet();
    if (!_ubicadas.containsAll(claves)) await _ubicar(ruta, claves);
    await _trazar(ruta);
  }

  Future<void> _ubicar(RutaCompartidaConductor ruta, Set<String> claves) async {
    try {
      final List<String> ids = <String>{
        for (final ParadaRutaConductor p in ruta.paradas)
          if (p.traslado.idPaciente case final String id) id,
      }.toList();
      final (
        Map<String, UbicacionDireccionEntity> pacientes,
        List<CentroHospitalarioEntity> centros,
        UbicacionEntity? gps,
      ) = await (_repository.getPuntosPacientes(ids), _repository.getCentros(), UbicacionRapida.obtener()).wait;
      _ubicadas = claves;
      if (isClosed) return;
      emit(state.copyWith(
        puntos: RutaMapaPuntos.resolver(paradas: ruta.paradas, pacientes: pacientes, centros: centros),
        salida: gps == null ? null : LatLng(gps.latitud, gps.longitud),
      ));
    } catch (e) {
      debugPrint('⚠️ [RutaMapaCubit] No se pudieron ubicar las paradas: $e');
    }
  }

  Future<void> _trazar(RutaCompartidaConductor ruta) async {
    final List<LatLng> puntos = <LatLng>[
      if (state.salida case final LatLng s) s,
      for (final ParadaRutaConductor p in ruta.paradas)
        if (RutaCompartidaConductor.pendiente(p))
          if (state.puntos[RutaMapaPuntos.clave(p)] case final LatLng ll) ll,
    ];
    final String clave = puntos.map((LatLng p) => '${p.latitude},${p.longitude}').join(';');
    if (clave == _claveTrazado) {
      if (state.cargando && !isClosed) emit(state.copyWith(cargando: false));
      return;
    }
    _claveTrazado = clave;
    final List<LatLng>? trazado = await _repository.getTrazado(puntos);
    if (isClosed) return;
    emit(RutaMapaState(cargando: false, puntos: state.puntos, salida: state.salida, trazado: trazado));
  }
}
