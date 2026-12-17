import 'package:get_it/get_it.dart';

import '../data/repositories/taller_repository_impl.dart';
import '../domain/repositories/taller_repository.dart';
import '../presentation/cubit/taller_averia_cubit.dart';
import '../presentation/cubit/taller_nueva_orden_cubit.dart';
import '../presentation/cubit/taller_orden_detalle_cubit.dart';
import '../presentation/cubit/taller_ordenes_cubit.dart';

/// Registro de dependencias del taller (órdenes de reparación), común a jefe de mantenimiento y mecánico
void registrarTaller(GetIt getIt) {
  getIt
    ..registerLazySingleton<TallerRepository>(TallerRepositoryImpl.new)
    ..registerFactory<TallerOrdenesCubit>(() => TallerOrdenesCubit(getIt<TallerRepository>()))
    ..registerFactory<TallerOrdenDetalleCubit>(() => TallerOrdenDetalleCubit(getIt<TallerRepository>()))
    ..registerFactory<TallerNuevaOrdenCubit>(() => TallerNuevaOrdenCubit(getIt<TallerRepository>()))
    ..registerFactory<TallerAveriaCubit>(() => TallerAveriaCubit(getIt<TallerRepository>()));
}
