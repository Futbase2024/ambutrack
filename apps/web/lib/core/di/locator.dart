import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.config.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/data/repositories/control_farmacia_repository_impl.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/repositories/control_farmacia_repository.dart';
import 'package:ambutrack_web/features/almacen/data/repositories/cima_repository_impl.dart';
import 'package:ambutrack_web/features/almacen/data/repositories/reposicion_repository_impl.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/cima_repository.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/producto_repository.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/stock_repository.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/cima/asignar_cn_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/cima/cima_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_vehiculo_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/data/repositories/importacion_cuadrante_repository_impl.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/repositories/importacion_cuadrante_repository.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/historial_importaciones_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_cubit.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/flota_material/flota_material_cubit.dart';
import 'package:ambutrack_web/features/informes/data/repositories/satisfaccion_repository_impl.dart';
import 'package:ambutrack_web/features/informes/domain/repositories/satisfaccion_repository.dart';
import 'package:ambutrack_web/features/informes/presentation/bloc/satisfaccion_informe_bloc.dart';
import 'package:ambutrack_web/features/personal/importacion/data/repositories/importacion_personal_repository_impl.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/repositories/importacion_personal_repository.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/cubit/importacion_personal_cubit.dart';
import 'package:ambutrack_web/features/taller/data/repositories/cita_mantenimiento_repository_impl.dart';
import 'package:ambutrack_web/features/taller/data/repositories/repuesto_taller_repository_impl.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/cita_mantenimiento_repository.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/repuesto_taller_repository.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_bloc.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/vehiculo_repository.dart';
import 'package:ambutrack_web/features/vehiculos/equipamiento/domain/repositories/equipamiento_vehiculo_repository.dart';
import 'package:ambutrack_web/features/vehiculos/equipamiento/presentation/cubit/lotes_linea_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/ficha_tecnica/data/repositories/ficha_tecnica_repository_impl.dart';
import 'package:ambutrack_web/features/vehiculos/ficha_tecnica/domain/repositories/ficha_tecnica_repository.dart';
import 'package:ambutrack_web/features/vehiculos/its/data/repositories/its_repository_impl.dart';
import 'package:ambutrack_web/features/vehiculos/its/domain/repositories/its_repository.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_edicion_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_flota_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_historial_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Localizador de servicios global usando GetIt
///
/// Este archivo maneja la inyección de dependencias de toda la aplicación.
/// Utiliza Injectable para la generación automática de código.
final GetIt getIt = GetIt.instance;

/// Módulo para registrar dependencias externas
@module
abstract class RegisterModule {
  /// Registro de SupabaseClient
  @lazySingleton
  SupabaseClient get supabaseClient => Supabase.instance.client;

  /// Registro de ContratoDataSource usando factory
  @lazySingleton
  ContratoDataSource get contratoDataSource => ContratoDataSourceFactory.createSupabase();

  /// Registro de ProvinciaDataSource usando factory
  @lazySingleton
  ProvinciaDataSource get provinciaDataSource => ProvinciaDataSourceFactory.createSupabase();

  /// Registro de ComunidadAutonomaDataSource usando factory
  @lazySingleton
  ComunidadAutonomaDataSource get comunidadAutonomaDataSource => ComunidadAutonomaDataSourceFactory.createSupabase();

  /// Registro de LocalidadDataSource usando factory
  @lazySingleton
  LocalidadDataSource get localidadDataSource => LocalidadDataSourceFactory.createSupabase();

  /// Registro de UsuarioDataSource usando factory
  @lazySingleton
  UsuarioDataSource get usuarioDataSource => UsuarioDataSourceFactory.createSupabase();

  /// Registro de TrasladoDataSource usando factory
  @lazySingleton
  TrasladoDataSource get trasladoDataSource => TrasladoDataSourceFactory.createSupabase();

  /// Registro de TPersonalDataSource usando factory
  @lazySingleton
  TPersonalDataSource get tpersonalDataSource => TPersonalDataSourceFactory.createSupabase();

  /// Registro de VehiculoDataSource usando factory
  @lazySingleton
  VehiculoDataSource get vehiculoDataSource => VehiculoDataSourceFactory.createSupabase();
}

/// Configuración de la inyección de dependencias
///
/// Esta función debe ser llamada al inicio de la aplicación
/// para registrar todas las dependencias.
@InjectableInit()
Future<void> configureDependencies() async => getIt.init();

/// Inicializa todas las dependencias de la aplicación
///
/// Función helper que debe ser llamada en main.dart
Future<void> initializeDependencies() async {
  await configureDependencies();
  // Registro manual (sin build_runner) de dependencias nuevas
  if (!getIt.isRegistered<ReposicionRepository>()) {
    getIt.registerLazySingleton<ReposicionRepository>(ReposicionRepositoryImpl.new);
  }
  _registrarIts();
  _registrarRepuestosTaller();
  _registrarSatisfaccion();
  _registrarImportacionCuadrante();
  _registrarImportacionPersonal();
  if (!getIt.isRegistered<ControlFarmaciaRepository>()) {
    // Almacén: control de caducidades de farmacia (revisión mensual)
    getIt.registerLazySingleton<ControlFarmaciaRepository>(ControlFarmaciaRepositoryImpl.new);
  }
  if (!getIt.isRegistered<FichaTecnicaRepository>()) {
    // Vehículos: lectura con IA de la tarjeta ITV
    getIt.registerLazySingleton<FichaTecnicaRepository>(FichaTecnicaRepositoryImpl.new);
  }
  if (!getIt.isRegistered<FlotaMaterialCubit>()) {
    // Dashboard: tarjetas de ITS y solicitudes de reposición
    getIt.registerFactory<FlotaMaterialCubit>(
      () => FlotaMaterialCubit(getIt<ItsRepository>(), getIt<ReposicionRepository>()),
    );
  }
  if (!getIt.isRegistered<TransferenciaVehiculoCubit>()) {
    // Almacén: asistentes de transferencia y reposición de vehículos
    getIt.registerFactory<TransferenciaVehiculoCubit>(
      () => TransferenciaVehiculoCubit(
        getIt<StockRepository>(),
        getIt<VehiculoRepository>(),
        getIt<EquipamientoVehiculoRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<MoverVehiculoCubit>()) {
    // Almacén: mover material de un vehículo a otro o de vuelta al almacén
    getIt.registerFactory<MoverVehiculoCubit>(
      () => MoverVehiculoCubit(
        getIt<ReposicionRepository>(),
        getIt<VehiculoRepository>(),
        getIt<EquipamientoVehiculoRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<CimaRepository>()) {
    // Almacén: consulta de medicamentos en CIMA (AEMPS) por código nacional o nombre
    getIt
      ..registerLazySingleton<CimaRepository>(CimaRepositoryImpl.new)
      ..registerFactory<CimaCubit>(() => CimaCubit(getIt<CimaRepository>()))
      ..registerFactory<AsignarCnCubit>(() => AsignarCnCubit(getIt<ProductoRepository>()));
  }
  if (!getIt.isRegistered<CitaMantenimientoRepository>()) {
    // Taller: programar citas de revisión/reparación/ITV con aviso a tráfico
    getIt.registerLazySingleton<CitaMantenimientoRepository>(CitaMantenimientoRepositoryImpl.new);
  }
  if (!getIt.isRegistered<LotesLineaCubit>()) {
    // Equipamiento de vehículo: pestaña de lotes de la línea
    getIt.registerFactory<LotesLineaCubit>(() => LotesLineaCubit(getIt<ReposicionRepository>()));
  }
}

/// Importación del cuadrante mensual desde Excel: repositorio y cubit (sin build_runner)
void _registrarImportacionCuadrante() {
  if (getIt.isRegistered<ImportacionCuadranteRepository>()) {
    return;
  }
  getIt
    ..registerLazySingleton<ImportacionCuadranteRepository>(ImportacionCuadranteRepositoryImpl.new)
    ..registerFactory<ImportacionCuadranteCubit>(
      () => ImportacionCuadranteCubit(getIt<ImportacionCuadranteRepository>()),
    )
    ..registerFactory<HistorialImportacionesCubit>(
      () => HistorialImportacionesCubit(getIt<ImportacionCuadranteRepository>()),
    );
}

/// Importación de personal desde el listado de nóminas: repositorio y cubit (sin build_runner)
void _registrarImportacionPersonal() {
  if (getIt.isRegistered<ImportacionPersonalRepository>()) {
    return;
  }
  getIt
    ..registerLazySingleton<ImportacionPersonalRepository>(ImportacionPersonalRepositoryImpl.new)
    ..registerFactory<ImportacionPersonalCubit>(
      () => ImportacionPersonalCubit(getIt<ImportacionPersonalRepository>()),
    );
}

/// Informe de satisfacción del paciente: repositorio y BLoC (sin build_runner)
void _registrarSatisfaccion() {
  if (getIt.isRegistered<SatisfaccionRepository>()) {
    return;
  }
  getIt
    ..registerLazySingleton<SatisfaccionRepository>(SatisfaccionRepositoryImpl.new)
    ..registerFactory<SatisfaccionInformeBloc>(() => SatisfaccionInformeBloc(getIt<SatisfaccionRepository>()));
}

/// Catálogo de repuestos del taller: repositorio y BLoC (sin build_runner)
void _registrarRepuestosTaller() {
  if (getIt.isRegistered<RepuestoTallerRepository>()) {
    return;
  }
  getIt
    ..registerLazySingleton<RepuestoTallerRepository>(RepuestoTallerRepositoryImpl.new)
    ..registerFactory<RepuestoTallerBloc>(() => RepuestoTallerBloc(getIt<RepuestoTallerRepository>()));
}

/// Módulo ITS (Inspección Técnico-Sanitaria): repositorio y cubits
void _registrarIts() {
  if (getIt.isRegistered<ItsRepository>()) {
    return;
  }
  getIt
    ..registerLazySingleton<ItsRepository>(ItsRepositoryImpl.new)
    ..registerFactory<ItsFlotaCubit>(() => ItsFlotaCubit(getIt<ItsRepository>()))
    ..registerFactory<ItsEdicionCubit>(() => ItsEdicionCubit(getIt<ItsRepository>()))
    ..registerFactoryParam<ItsHistorialCubit, String, void>(
      (String vehiculoId, void _) => ItsHistorialCubit(getIt<ItsRepository>(), vehiculoId),
    );
}