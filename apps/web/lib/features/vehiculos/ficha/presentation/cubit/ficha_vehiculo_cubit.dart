import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:ambutrack_web/features/mantenimiento/domain/repositories/mantenimiento_repository.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/consumo_combustible_repository.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/incidencia_vehiculo_repository.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/vehiculo_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Estado de la ficha completa de un vehículo
class FichaVehiculoState extends Equatable {
  const FichaVehiculoState({
    this.vehiculo,
    this.consumos = const <ConsumoCombustibleEntity>[],
    this.averias = const <IncidenciaVehiculoEntity>[],
    this.mantenimientos = const <MantenimientoEntity>[],
    this.botellasOxigeno = const <BotellaOxigenoEntity>[],
    this.cargando = true,
    this.error,
  });

  final VehiculoEntity? vehiculo;
  final List<ConsumoCombustibleEntity> consumos;
  final List<IncidenciaVehiculoEntity> averias;
  final List<MantenimientoEntity> mantenimientos;

  /// Botellas de oxígeno de la dotación con su última lectura (registrada desde el móvil)
  final List<BotellaOxigenoEntity> botellasOxigeno;
  final bool cargando;
  final String? error;

  @override
  List<Object?> get props => <Object?>[vehiculo, consumos, averias, mantenimientos, botellasOxigeno, cargando, error];
}

/// Carga el vehículo y sus registros propios (repostajes, averías,
/// mantenimientos y niveles de oxígeno). ITV, documentación y órdenes de taller llegan por sus BLoCs.
class FichaVehiculoCubit extends Cubit<FichaVehiculoState> {
  FichaVehiculoCubit({
    required this.vehiculoId,
    required VehiculoRepository vehiculos,
    required ConsumoCombustibleRepository consumos,
    required IncidenciaVehiculoRepository averias,
    required MantenimientoRepository mantenimientos,
    required ReposicionRepository reposicion,
  })  : _vehiculos = vehiculos,
        _consumos = consumos,
        _averias = averias,
        _mantenimientos = mantenimientos,
        _reposicion = reposicion,
        super(const FichaVehiculoState());

  final String vehiculoId;
  final VehiculoRepository _vehiculos;
  final ConsumoCombustibleRepository _consumos;
  final IncidenciaVehiculoRepository _averias;
  final MantenimientoRepository _mantenimientos;
  final ReposicionRepository _reposicion;

  /// Carga (o recarga en segundo plano si ya hay datos) la ficha
  Future<void> cargar() async {
    if (state.vehiculo == null) {
      emit(const FichaVehiculoState());
    }
    try {
      final (
        VehiculoEntity vehiculo,
        List<ConsumoCombustibleEntity> consumos,
        List<IncidenciaVehiculoEntity> averias,
        List<MantenimientoEntity> mantenimientos,
        List<BotellaOxigenoEntity> botellasOxigeno,
      ) = await (
        _vehiculos.getById(vehiculoId),
        _seguro(_consumos.getByVehiculo(vehiculoId), 'repostajes'),
        _seguro(_averias.getByVehiculoId(vehiculoId), 'averías'),
        _seguro(_cargarMantenimientos(), 'mantenimientos'),
        _seguro(_reposicion.getEstadoOxigeno(vehiculoId), 'niveles de oxígeno'),
      ).wait;
      if (isClosed) {
        return;
      }
      emit(FichaVehiculoState(
        vehiculo: vehiculo,
        consumos: consumos,
        averias: averias,
        mantenimientos: mantenimientos,
        botellasOxigeno: botellasOxigeno,
        cargando: false,
      ));
    } catch (e) {
      debugPrint('❌ FichaVehiculoCubit: error al cargar $vehiculoId - $e');
      if (!isClosed) {
        emit(FichaVehiculoState(vehiculo: state.vehiculo, cargando: false, error: e.toString()));
      }
    }
  }

  Future<List<MantenimientoEntity>> _cargarMantenimientos() async {
    final Either<Exception, List<MantenimientoEntity>> r = await _mantenimientos.getByVehiculo(vehiculoId);
    return r.fold((Exception e) => throw e, (List<MantenimientoEntity> l) => l);
  }

  /// Un fallo en un listado secundario no impide mostrar la ficha
  static Future<List<T>> _seguro<T>(Future<List<T>> f, String origen) async {
    try {
      return await f;
    } catch (e) {
      debugPrint('⚠️ FichaVehiculoCubit: no se pudieron cargar $origen - $e');
      return <T>[];
    }
  }
}
