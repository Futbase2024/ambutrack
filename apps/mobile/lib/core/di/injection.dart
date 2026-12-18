import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/alertas_turno/data/repositories/alertas_turno_repository_impl.dart';
import '../../features/alertas_turno/domain/repositories/alertas_turno_repository.dart';
import '../../features/alertas_turno/presentation/cubit/alertas_turno_cubit.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/caducidades/data/repositories/caducidades_repository_impl.dart';
import '../../features/caducidades/domain/repositories/caducidades_repository.dart';
import '../../features/caducidades/presentation/bloc/caducidades_bloc.dart';
import '../../features/checklist_ambulancia/data/repositories/checklist_repository_impl.dart';
import '../../features/checklist_ambulancia/domain/repositories/checklist_repository.dart';
import '../../features/checklist_ambulancia/presentation/bloc/checklist_bloc.dart';
import '../../features/consumo_material/di/consumo_material_di.dart';
import '../../features/encuesta_satisfaccion/di/encuesta_satisfaccion_di.dart';
import '../../features/equipamiento/data/repositories/equipamiento_repository_impl.dart';
import '../../features/equipamiento/domain/repositories/equipamiento_repository.dart';
import '../../features/equipamiento/presentation/bloc/equipamiento_bloc.dart';
import '../../features/its/di/its_di.dart';
import '../../features/jefe_mantenimiento/di/jefe_mantenimiento_di.dart';
import '../../features/taller/di/taller_di.dart';
import '../../features/jefe_personal/di/jefe_personal_di.dart';
import '../../features/jefe_trafico/di/jefe_trafico_di.dart';
import '../../features/notificaciones/data/repositories/notificaciones_repository_impl.dart';
import '../../features/notificaciones/domain/repositories/notificaciones_repository.dart';
import '../../features/notificaciones/presentation/bloc/notificaciones_bloc.dart';
import '../../features/notificaciones/services/local_notifications_service.dart';
import '../../features/oxigeno/di/oxigeno_di.dart';
import '../../features/partes_diarios/data/repositories/parte_diario_pdf_repository_impl.dart';
import '../../features/partes_diarios/domain/repositories/parte_diario_pdf_repository.dart';
import '../../features/pedido_material/di/pedido_material_di.dart';
import '../../features/perfil/data/repositories/perfil_repository_impl.dart';
import '../../features/perfil/domain/repositories/perfil_repository.dart';
import '../../features/registro_horario/data/repositories/registro_horario_repository_impl.dart';
import '../../features/registro_horario/data/repositories/turno_actual_repository_impl.dart';
import '../../features/registro_horario/domain/repositories/registro_horario_repository.dart';
import '../../features/registro_horario/domain/repositories/turno_actual_repository.dart';
import '../../features/registro_horario/presentation/bloc/registro_horario_bloc.dart';
import '../../features/registro_horario/services/avisos_jornada_service.dart';
import '../../features/responsable_farmacia/di/responsable_farmacia_di.dart';
import '../../features/servicios/data/repositories/incidencias_servicio_repository_impl.dart';
import '../../features/servicios/data/repositories/ruta_mapa_repository_impl.dart';
import '../../features/servicios/data/repositories/traslado_catalogos_repository_impl.dart';
import '../../features/servicios/data/repositories/traslados_repository_impl.dart';
import '../../features/servicios/domain/repositories/incidencias_servicio_repository.dart';
import '../../features/servicios/domain/repositories/ruta_mapa_repository.dart';
import '../../features/servicios/domain/repositories/traslado_catalogos_repository.dart';
import '../../features/servicios/domain/repositories/traslados_repository.dart';
import '../../features/servicios/presentation/bloc/traslados_bloc.dart';
import '../../features/servicios/presentation/cubit/historico_incidencias_cubit.dart';
import '../../features/servicios/presentation/cubit/incidencia_servicio_cubit.dart';
import '../../features/servicios/presentation/cubit/ruta_mapa_cubit.dart';
import '../../features/servicios/presentation/cubit/traslado_cronologia_cubit.dart';
import '../../features/servicios/presentation/cubit/traslado_detalle_extras_cubit.dart';
import '../../features/servicios/services/sincronizacion_traslados_service.dart';
import '../../features/tramites/data/repositories/ausencias_repository_impl.dart';
import '../../features/tramites/data/repositories/saldos_ausencia_repository_impl.dart';
import '../../features/tramites/data/repositories/tipos_ausencia_repository_impl.dart';
import '../../features/tramites/data/repositories/vacaciones_repository_impl.dart';
import '../../features/tramites/domain/repositories/ausencias_repository.dart';
import '../../features/tramites/domain/repositories/saldos_ausencia_repository.dart';
import '../../features/tramites/domain/repositories/tipos_ausencia_repository.dart';
import '../../features/tramites/domain/repositories/vacaciones_repository.dart';
import '../../features/tramites/presentation/bloc/ausencias_bloc.dart';
import '../../features/tramites/presentation/bloc/vacaciones_bloc.dart';
import '../../features/tramites/presentation/cubit/anular_tramite_cubit.dart';
import '../../features/tramites/presentation/cubit/saldos_tramites_cubit.dart';
import '../../features/vehiculo/data/repositories/checklist_vehiculo_repository_impl.dart';
import '../../features/vehiculo/data/repositories/incidencias_repository_impl.dart';
import '../../features/vehiculo/data/repositories/itv_revisiones_repository_impl.dart';
import '../../features/vehiculo/domain/repositories/checklist_vehiculo_repository.dart';
import '../../features/vehiculo/domain/repositories/incidencias_repository.dart';
import '../../features/vehiculo/domain/repositories/itv_revisiones_repository.dart';
import '../../features/vehiculo/presentation/bloc/checklist/checklist_bloc.dart' as vehiculo_checklist;
import '../../features/vehiculo/presentation/bloc/historial/historial_vehiculo_cubit.dart';
import '../../features/vehiculo/presentation/bloc/incidencias/incidencias_bloc.dart';
import '../../features/vehiculo/presentation/bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../services/app_lock_service.dart';
import '../services/cola_offline_service.dart';
import '../services/preferencias_dispositivo_service.dart';
import '../services/push_notifications_service.dart';
import '../services/sincronizacion_offline_service.dart';

/// Localizador de servicios global usando GetIt
final GetIt getIt = GetIt.instance;

/// Configuración de la inyección de dependencias
///
/// Registra todas las dependencias manualmente.
Future<void> configureDependencies() async {
  // ===== CORE =====

  // Registro de SupabaseClient
  getIt.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);

  // Preferencias del dispositivo (modo personal/compartido, DNI recordado...)
  final PreferenciasDispositivoService preferencias = PreferenciasDispositivoService();
  await preferencias.init();
  getIt.registerSingleton<PreferenciasDispositivoService>(preferencias);

  // Cola offline (cambios pendientes de enviar cuando vuelva la conexión)
  final ColaOfflineService colaOffline = ColaOfflineService();
  await colaOffline.init();
  getIt.registerSingleton<ColaOfflineService>(colaOffline);
  // Reenvío de fichajes, checklists e incidencias guardados sin conexión
  getIt.registerSingleton<SincronizacionOfflineService>(SincronizacionOfflineService(cola: colaOffline));

  // Bloqueo por inactividad (huella / PIN)
  getIt.registerLazySingleton<AppLockService>(() => AppLockService(getIt<PreferenciasDispositivoService>()));

  getIt.registerLazySingleton<PerfilRepository>(() => PerfilRepositoryImpl());

  // Caducidades del técnico y del vehículo en turno (indicador global)
  getIt.registerLazySingleton<AlertasTurnoRepository>(() => AlertasTurnoRepositoryImpl());
  getIt.registerLazySingleton<AlertasTurnoCubit>(() => AlertasTurnoCubit(getIt<AlertasTurnoRepository>()));

  // DataSources
  getIt.registerLazySingleton<TPersonalDataSource>(() => TPersonalDataSourceFactory.createSupabase());

  // ===== AUTH =====

  // Notificaciones push (FCM): se desactiva sola si falta la config de Firebase
  getIt.registerLazySingleton<PushNotificationsService>(
    () => PushNotificationsService(local: getIt<LocalNotificationsService>()),
  );

  // Repository (antes de cerrar sesión, el móvil deja de recibir los push del usuario)
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(alCerrarSesion: () => getIt<PushNotificationsService>().desactivar()),
  );

  // BLoC (Singleton para mantener el estado global de autenticación)
  getIt.registerLazySingleton<AuthBloc>(
    () => AuthBloc(authRepository: getIt<AuthRepository>(), tpersonalDataSource: getIt<TPersonalDataSource>()),
  );

  // ===== REGISTRO HORARIO =====

  // Repository
  getIt.registerLazySingleton<RegistroHorarioRepository>(
    () => RegistroHorarioRepositoryImpl(offline: getIt<SincronizacionOfflineService>()),
  );

  getIt.registerLazySingleton<TurnoActualRepository>(() => TurnoActualRepositoryImpl());

  // Avisos locales de fin y exceso de jornada
  getIt.registerLazySingleton<AvisosJornadaService>(() => AvisosJornadaService(getIt<TurnoActualRepository>()));

  // BLoC (Singleton para mantener el estado del turno globalmente)
  getIt.registerLazySingleton<RegistroHorarioBloc>(
    () => RegistroHorarioBloc(
      registroHorarioRepository: getIt<RegistroHorarioRepository>(),
      turnoActualRepository: getIt<TurnoActualRepository>(),
      authBloc: getIt<AuthBloc>(),
      avisosJornada: getIt<AvisosJornadaService>(),
    ),
  );

  // ===== PARTE DIARIO (PDF) =====
  getIt.registerLazySingleton<ParteDiarioPdfRepository>(() => ParteDiarioPdfRepositoryImpl());

  // ===== SERVICIOS/TRASLADOS =====

  // Repository (el datasource se crea internamente usando el factory del core package)
  getIt.registerLazySingleton<TrasladosRepository>(() => TrasladosRepositoryImpl(cola: getIt<ColaOfflineService>()));

  // Reenvío automático de los cambios de estado guardados sin conexión
  getIt.registerSingleton<SincronizacionTrasladosService>(
    SincronizacionTrasladosService(repository: getIt<TrasladosRepository>(), cola: getIt<ColaOfflineService>())
      ..iniciar(),
  );

  // BLoC (Factory para crear nueva instancia en cada página)
  getIt.registerFactory<TrasladosBloc>(() => TrasladosBloc(getIt<TrasladosRepository>()));

  // Catálogos del detalle (centros, tipos de ambulancia) + Cubit de extras
  getIt.registerLazySingleton<TrasladoCatalogosRepository>(() => TrasladoCatalogosRepositoryImpl());
  getIt.registerFactory<TrasladoDetalleExtrasCubit>(
    () => TrasladoDetalleExtrasCubit(getIt<TrasladoCatalogosRepository>()),
  );
  // Mapa de la ruta compartida del conductor
  getIt.registerLazySingleton<RutaMapaRepository>(
    () => RutaMapaRepositoryImpl(catalogos: getIt<TrasladoCatalogosRepository>()),
  );
  getIt.registerFactory<RutaMapaCubit>(() => RutaMapaCubit(getIt<RutaMapaRepository>()));
  getIt.registerFactory<TrasladoCronologiaCubit>(() => TrasladoCronologiaCubit(getIt<TrasladosRepository>()));

  // Incidencias de servicio (no localizado, rechaza...) → coordinación
  getIt.registerLazySingleton<IncidenciasServicioRepository>(
    () => IncidenciasServicioRepositoryImpl(offline: getIt<SincronizacionOfflineService>()),
  );
  getIt.registerFactory<IncidenciaServicioCubit>(
    () => IncidenciaServicioCubit(getIt<IncidenciasServicioRepository>(), getIt<ColaOfflineService>()),
  );
  getIt.registerFactory<HistoricoIncidenciasCubit>(
    () => HistoricoIncidenciasCubit(getIt<IncidenciasServicioRepository>()),
  );

  // ===== TRÁMITES =====

  // Repositories (el datasource se crea internamente usando el factory del core package)
  getIt.registerLazySingleton<VacacionesRepository>(() => VacacionesRepositoryImpl());

  getIt.registerLazySingleton<AusenciasRepository>(() => AusenciasRepositoryImpl());

  getIt.registerLazySingleton<TiposAusenciaRepository>(() => TiposAusenciaRepositoryImpl());

  getIt.registerLazySingleton<SaldosAusenciaRepository>(() => SaldosAusenciaRepositoryImpl());

  getIt.registerFactory<SaldosTramitesCubit>(() => SaldosTramitesCubit(getIt<SaldosAusenciaRepository>()));

  getIt.registerFactory<AnularTramiteCubit>(
    () => AnularTramiteCubit(getIt<VacacionesRepository>(), getIt<AusenciasRepository>()),
  );

  // BLoCs (Factory para crear nueva instancia en cada página)
  getIt.registerFactory<VacacionesBloc>(
    () => VacacionesBloc(getIt<VacacionesRepository>(), getIt<NotificacionesRepository>(), getIt<AuthBloc>()),
  );

  getIt.registerFactory<AusenciasBloc>(
    () => AusenciasBloc(
      getIt<AusenciasRepository>(),
      getIt<TiposAusenciaRepository>(),
      getIt<NotificacionesRepository>(),
      getIt<AuthBloc>(),
    ),
  );

  // ===== INCIDENCIAS VEHÍCULO =====

  // Repository
  getIt.registerLazySingleton<IncidenciasRepository>(
    () => IncidenciasRepositoryImpl(offline: getIt<SincronizacionOfflineService>()),
  );

  // BLoC (Factory para crear nueva instancia en cada página)
  getIt.registerFactory<IncidenciasBloc>(() => IncidenciasBloc(getIt<IncidenciasRepository>()));

  // ===== CHECKLIST VEHÍCULO =====

  // Repository
  getIt.registerLazySingleton<ChecklistVehiculoRepository>(() => ChecklistVehiculoRepositoryImpl());

  // BLoC (Factory para crear nueva instancia en cada página)
  getIt.registerFactory<vehiculo_checklist.ChecklistBloc>(
    () => vehiculo_checklist.ChecklistBloc(getIt<ChecklistVehiculoRepository>(), getIt<AuthBloc>()),
  );

  // ===== HISTORIAL DEL VEHÍCULO =====

  getIt.registerLazySingleton<ItvRevisionesRepository>(() => ItvRevisionesRepositoryImpl());

  getIt.registerFactory<HistorialVehiculoCubit>(
    () => HistorialVehiculoCubit(
      getIt<ChecklistVehiculoRepository>(),
      getIt<IncidenciasRepository>(),
      getIt<ItvRevisionesRepository>(),
    ),
  );

  // ===== VEHÍCULO ASIGNADO =====

  // BLoC (Factory para crear nueva instancia en cada página)
  getIt.registerFactory<VehiculoAsignadoBloc>(() {
    final authBloc = getIt<AuthBloc>();
    final authState = authBloc.state;
    // Usar Personal ID (necesario para buscar turnos y vehículos asignados)
    // Si no hay personal, usar user.id como fallback
    final userId = authState is AuthAuthenticated ? (authState.personal?.id ?? authState.user.id) : '';
    return VehiculoAsignadoBloc(userId: userId);
  });

  // ===== EQUIPAMIENTO (dotación del vehículo por plantilla) =====

  // Repository
  getIt.registerLazySingleton<EquipamientoRepository>(() => EquipamientoRepositoryImpl());

  // BLoC (Factory para crear nueva instancia en cada página)
  getIt.registerFactory<EquipamientoBloc>(() => EquipamientoBloc(getIt<EquipamientoRepository>()));

  // ===== CADUCIDADES (Nueva feature) =====

  // Repository
  getIt.registerLazySingleton<CaducidadesRepository>(() => CaducidadesRepositoryImpl());

  // BLoC (Factory para crear nueva instancia en cada página)
  getIt.registerFactory<CaducidadesBloc>(() => CaducidadesBloc(repository: getIt<CaducidadesRepository>()));

  // ===== CHECKLIST AMBULANCIA =====

  // Repository
  getIt.registerLazySingleton<ChecklistRepository>(
    () => ChecklistRepositoryImpl(offline: getIt<SincronizacionOfflineService>()),
  );

  // BLoC (Factory para crear nueva instancia en cada página)
  getIt.registerFactory<ChecklistBloc>(() => ChecklistBloc(repository: getIt<ChecklistRepository>()));

  // ===== NOTIFICACIONES =====

  // Servicio de notificaciones locales (Singleton)
  getIt.registerLazySingleton<LocalNotificationsService>(() => LocalNotificationsService());

  // Repository
  getIt.registerLazySingleton<NotificacionesRepository>(
    () => NotificacionesRepositoryImpl(authBloc: getIt<AuthBloc>()),
  );

  // BLoC (Factory para crear nueva instancia en cada página)
  // Esto es necesario porque el BLoC necesita el usuario autenticado
  // para configurar los streams Realtime correctamente
  getIt.registerFactory<NotificacionesBloc>(
    () => NotificacionesBloc(
      repository: getIt<NotificacionesRepository>(),
      localNotificationsService: getIt<LocalNotificationsService>(),
    ),
  );

  // ===== MODOS DE JEFATURA (multirol) =====
  registrarIts(getIt);
  registrarJefePersonal(getIt);
  registrarJefeMantenimiento(getIt);
  registrarTaller(getIt);
  registrarJefeTrafico(getIt);
  registrarResponsableFarmacia(getIt);

  // ===== REPOSICIÓN DE MATERIAL (técnico) =====
  registrarPedidoMaterial(getIt);
  registrarOxigeno(getIt);
  registrarConsumoMaterial(getIt);

  // ===== ENCUESTA DE SATISFACCIÓN DEL PACIENTE =====
  registrarEncuestaSatisfaccion(getIt);

  // Los repositorios con cola offline registran su procesador al crearse:
  // se crean ya para poder enviar lo pendiente desde el arranque
  getIt<RegistroHorarioRepository>();
  getIt<IncidenciasRepository>();
  getIt<ChecklistRepository>();
  getIt<IncidenciasServicioRepository>();
  getIt<SincronizacionOfflineService>().iniciar();
}
