import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../domain/repositories/jt_recursos_repository.dart';
import '../../domain/repositories/jt_traslados_repository.dart';
import '../utils/jt_formato.dart';
import '../utils/jt_resumen_dia.dart';

/// Vehículo con su última posición y sus traslados de hoy
class JtVehiculoFlota extends Equatable {
  const JtVehiculoFlota({required this.vehiculo, required this.traslados, this.ubicacion});

  final VehiculoEntity vehiculo;
  final UbicacionVehiculoEntity? ubicacion;

  /// Traslados de hoy asignados al vehículo, por hora
  final List<TrasladoEntity> traslados;

  /// Traslado en curso ahora mismo (si lo hay)
  TrasladoEntity? get enCurso {
    for (final TrasladoEntity t in traslados) {
      if (GrupoTraslado.enCurso.contiene(t)) {
        return t;
      }
    }
    return null;
  }

  /// Posición enviada en los últimos 15 minutos
  bool get gpsReciente {
    final UbicacionVehiculoEntity? u = ubicacion;
    return u != null && DateTime.now().difference(u.timestamp.toLocal()) <= JtResumenDia.gpsReciente;
  }

  @override
  List<Object?> get props => <Object?>[vehiculo, ubicacion, traslados];
}

enum VistaFlota { lista, mapa }

class JtFlotaState extends Equatable {
  const JtFlotaState({
    this.carga = CargaJefatura.cargando,
    this.vehiculos = const <JtVehiculoFlota>[],
    this.vista = VistaFlota.lista,
    this.soloEnServicio = false,
    this.error,
  });

  final CargaJefatura carga;
  final List<JtVehiculoFlota> vehiculos;
  final VistaFlota vista;
  final bool soloEnServicio;
  final String? error;

  List<JtVehiculoFlota> get visibles =>
      soloEnServicio ? vehiculos.where((JtVehiculoFlota v) => v.enCurso != null).toList() : vehiculos;

  int get enServicio => vehiculos.where((JtVehiculoFlota v) => v.enCurso != null).length;

  JtFlotaState copyWith({CargaJefatura? carga, List<JtVehiculoFlota>? vehiculos, VistaFlota? vista, bool? solo}) {
    return JtFlotaState(
      carga: carga ?? this.carga,
      vehiculos: vehiculos ?? this.vehiculos,
      vista: vista ?? this.vista,
      soloEnServicio: solo ?? soloEnServicio,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, vehiculos, vista, soloEnServicio, error];
}

/// Flota con última posición GPS y servicio actual
class JtFlotaCubit extends Cubit<JtFlotaState> {
  JtFlotaCubit(this._recursos, this._traslados) : super(const JtFlotaState());

  final JtRecursosRepository _recursos;
  final JtTrasladosRepository _traslados;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _recursos.getVehiculos(),
        _recursos.getUltimasUbicaciones(),
        _traslados.getByFecha(DateTime.now()),
      ]);
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          carga: CargaJefatura.listo,
          vehiculos: _combinar(
            r[0] as List<VehiculoEntity>,
            r[1] as List<UbicacionVehiculoEntity>,
            r[2] as List<TrasladoEntity>,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ [JtFlotaCubit] Error al cargar: $e');
      if (!isClosed) {
        emit(
          JtFlotaState(
            carga: CargaJefatura.error,
            vista: state.vista,
            soloEnServicio: state.soloEnServicio,
            error: 'No se ha podido cargar la flota.',
          ),
        );
      }
    }
  }

  void cambiarVista(VistaFlota vista) => emit(state.copyWith(vista: vista));

  void soloEnServicio({required bool valor}) => emit(state.copyWith(solo: valor));

  static List<JtVehiculoFlota> _combinar(
    List<VehiculoEntity> vehiculos,
    List<UbicacionVehiculoEntity> ubicaciones,
    List<TrasladoEntity> traslados,
  ) {
    final Map<String, UbicacionVehiculoEntity> porVehiculo = <String, UbicacionVehiculoEntity>{
      for (final UbicacionVehiculoEntity u in ubicaciones) u.vehiculoId: u,
    };
    final List<TrasladoEntity> ordenados = List<TrasladoEntity>.of(traslados)..sort(compararPorHora);
    return ordenarFlota(vehiculos.where((VehiculoEntity v) => v.estado != VehiculoEstado.baja).toList())
        .map(
          (VehiculoEntity v) => JtVehiculoFlota(
            vehiculo: v,
            ubicacion: porVehiculo[v.id],
            traslados: ordenados.where((TrasladoEntity t) => t.idVehiculo == v.id).toList(),
          ),
        )
        .toList();
  }
}
