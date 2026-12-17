import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../its/domain/repositories/its_repository.dart';
import '../../../its/presentation/utils/its_formato.dart';
import '../../domain/repositories/rf_almacen_repository.dart';
import '../../domain/repositories/rf_flota_repository.dart';
import '../utils/rf_formato.dart';
import '../utils/rf_linea_stock.dart';

class RfInicioState extends Equatable {
  const RfInicioState({
    this.carga = CargaJefatura.cargando,
    this.lineas = const <RfLineaStock>[],
    this.vehiculos = const <String, VehiculoEntity>{},
    this.botellas = const <BotellaOxigenoEntity>[],
    this.its = const <ItsEstadoVehiculoEntity>[],
    this.error,
  });

  final CargaJefatura carga;

  /// Stock del almacén con nombre y categoría de producto
  final List<RfLineaStock> lineas;

  /// Vehículos por ID (para mostrar indicativo y matrícula)
  final Map<String, VehiculoEntity> vehiculos;

  /// Botellas de gas de la flota con su última lectura
  final List<BotellaOxigenoEntity> botellas;

  /// Estado de ITS de la flota
  final List<ItsEstadoVehiculoEntity> its;
  final String? error;

  /// Lotes caducados, que caducan pronto o con stock bajo (los caducados primero)
  List<RfLineaStock> get alertas {
    final List<RfLineaStock> r = lineas
        .where((RfLineaStock l) => l.stock.cantidadActual > 0 && (l.requiereAtencion || l.caducado))
        .toList();
    int peso(RfLineaStock l) => l.caducado ? 0 : ((l.diasCaducidad ?? 999) <= rfDiasCaducaPronto ? 1 : 2);
    return r..sort((RfLineaStock a, RfLineaStock b) {
      final int p = peso(a).compareTo(peso(b));
      return p != 0 ? p : (a.diasCaducidad ?? 999).compareTo(b.diasCaducidad ?? 999);
    });
  }

  /// Productos con stock bajo o algún lote caducado
  int get stockBajoOCaducado =>
      lineas.where((RfLineaStock l) => l.stockBajo || (l.caducado && l.stock.cantidadActual > 0)).length;

  /// Botellas en o por debajo del umbral (las más vacías primero)
  List<BotellaOxigenoEntity> get botellasBajas =>
      botellas.where((BotellaOxigenoEntity b) => b.bajo).toList()
        ..sort((BotellaOxigenoEntity a, BotellaOxigenoEntity b) => (a.nivelPct ?? 0).compareTo(b.nivelPct ?? 0));

  /// ITS que vencen en ≤30 días, caducadas o desfavorables (las más urgentes primero)
  List<ItsEstadoVehiculoEntity> get itsAvisos =>
      its.where((ItsEstadoVehiculoEntity e) => itsRequiereAtencion(e.estado)).toList()
        ..sort(
          (ItsEstadoVehiculoEntity a, ItsEstadoVehiculoEntity b) =>
              (a.diasRestantes ?? -999).compareTo(b.diasRestantes ?? -999),
        );

  @override
  List<Object?> get props => <Object?>[carga, lineas, vehiculos, botellas, its, error];
}

/// Inicio del responsable de farmacia: alertas del almacén, oxígeno e ITS de la flota
class RfInicioCubit extends Cubit<RfInicioState> {
  RfInicioCubit(this._almacen, this._flota, this._its) : super(const RfInicioState());

  final RfAlmacenRepository _almacen;
  final RfFlotaRepository _flota;
  final ItsRepository _its;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _almacen.getStock(),
        _almacen.getProductos(),
        _flota.getVehiculos(),
        _opcional(_flota.getOxigenoFlota(), <BotellaOxigenoEntity>[], 'oxígeno'),
        _opcional(_its.getEstadoFlota(), <ItsEstadoVehiculoEntity>[], 'ITS'),
      ]);
      emit(
        RfInicioState(
          carga: CargaJefatura.listo,
          lineas: lineasStock(r[0] as List<StockEntity>, r[1] as List<ProductoEntity>),
          vehiculos: <String, VehiculoEntity>{for (final VehiculoEntity v in r[2] as List<VehiculoEntity>) v.id: v},
          botellas: r[3] as List<BotellaOxigenoEntity>,
          its: r[4] as List<ItsEstadoVehiculoEntity>,
        ),
      );
    } catch (e) {
      debugPrint('❌ [RfInicioCubit] Error al cargar: $e');
      emit(
        RfInicioState(
          carga: CargaJefatura.error,
          lineas: state.lineas,
          vehiculos: state.vehiculos,
          botellas: state.botellas,
          its: state.its,
          error: 'No se ha podido cargar el almacén.',
        ),
      );
    }
  }

  /// Oxígeno e ITS son informativos: si fallan, el Inicio sigue siendo usable
  static Future<List<T>> _opcional<T>(Future<List<T>> futuro, List<T> vacio, String que) async {
    try {
      return await futuro;
    } catch (e) {
      debugPrint('⚠️ [RfInicioCubit] Sin datos de $que: $e');
      return vacio;
    }
  }
}
