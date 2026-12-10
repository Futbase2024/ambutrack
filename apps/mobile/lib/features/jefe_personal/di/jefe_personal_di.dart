import 'package:get_it/get_it.dart';

import '../data/repositories/jefatura_personal_repository_impl.dart';
import '../domain/repositories/jefatura_personal_repository.dart';
import '../presentation/cubit/jp_candidatos_cubit.dart';
import '../presentation/cubit/jp_cuadrante_cubit.dart';
import '../presentation/cubit/jp_ficha_cubit.dart';
import '../presentation/cubit/jp_fichajes_cubit.dart';
import '../presentation/cubit/jp_plantilla_cubit.dart';
import '../presentation/cubit/jp_resumen_cubit.dart';
import '../presentation/cubit/jp_solicitudes_cubit.dart';

/// Registro de dependencias del modo Jefe de Personal (repositorios, blocs y cubits)
void registrarJefePersonal(GetIt getIt) {
  getIt.registerLazySingleton<JefaturaPersonalRepository>(() => JefaturaPersonalRepositoryImpl());
  getIt.registerFactory<JpResumenCubit>(() => JpResumenCubit(getIt<JefaturaPersonalRepository>()));
  getIt.registerFactory<JpSolicitudesCubit>(() => JpSolicitudesCubit(getIt<JefaturaPersonalRepository>()));
  getIt.registerFactory<JpPlantillaCubit>(() => JpPlantillaCubit(getIt<JefaturaPersonalRepository>()));
  getIt.registerFactory<JpFichaCubit>(() => JpFichaCubit(getIt<JefaturaPersonalRepository>()));
  getIt.registerFactory<JpCuadranteCubit>(() => JpCuadranteCubit(getIt<JefaturaPersonalRepository>()));
  getIt.registerFactory<JpFichajesCubit>(() => JpFichajesCubit(getIt<JefaturaPersonalRepository>()));
  getIt.registerFactory<JpCandidatosCubit>(() => JpCandidatosCubit(getIt<JefaturaPersonalRepository>()));
}
