import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/flavors.dart';
import 'core/config/supabase_config.dart';
import 'core/di/injection.dart';
import 'core/services/push_notifications_service.dart';
import 'core/utils/cronometro_arranque.dart';
import 'features/notificaciones/services/local_notifications_service.dart';

/// Entry point para Android en modo PRODUCCIÓN
void main() async {
  // Configurar flavor
  CronometroArranque.iniciarArranque();
  F.appFlavor = Flavor.prod;

  // Inicialización básica
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar locale español para fechas
  await initializeDateFormatting('es_ES');
  CronometroArranque.marca('main: formato de fechas');

  // Inicializar Hive (offline storage)
  await Hive.initFlutter();
  CronometroArranque.marca('main: Hive');

  // Inicializar Supabase
  await Supabase.initialize(
    url: SupabaseConfig.prodUrl,
    publishableKey: SupabaseConfig.prodAnonKey,
  );
  CronometroArranque.marca('main: Supabase');

  // Inicializar Dependency Injection (GetIt + Injectable)
  await configureDependencies();
  CronometroArranque.marca('main: inyección de dependencias');

  // Notificaciones locales (crea los canales Android que usan también los push)
  try {
    final LocalNotificationsService notificationsService = getIt<LocalNotificationsService>();
    await notificationsService.initialize();
    await notificationsService.solicitarPermisos();
  } catch (e) {
    debugPrint('❌ Error al inicializar notificaciones: $e');
  }
  CronometroArranque.marca('main: notificaciones locales + permisos');

  // Notificaciones push (FCM)
  await getIt<PushNotificationsService>().inicializar();
  CronometroArranque.marca('main: Firebase push');

  // Ejecutar app
  runApp(const App());
  WidgetsBinding.instance.addPostFrameCallback((_) => CronometroArranque.marca('Primer frame pintado'));
}
