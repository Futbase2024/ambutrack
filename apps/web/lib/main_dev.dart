import 'package:ambutrack_web/app/app.dart';
import 'package:ambutrack_web/app/flavors.dart';
import 'package:ambutrack_web/core/providers/app_providers.dart';
import 'package:ambutrack_web/core/supabase/supabase_options.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  F.appFlavor = Flavor.dev;
  WidgetsFlutterBinding.ensureInitialized();

  // Workaround temporal para error de widget inspector en Flutter Web
  // https://github.com/flutter/flutter/issues/xxxxx
  if (kIsWeb && kDebugMode) {
    FlutterError.onError = (FlutterErrorDetails details) {
      // Ignorar errores específicos del inspector de widgets
      if (details.exception.toString().contains('DiagnosticsNode') ||
          details.exception.toString().contains('LegacyJavaScriptObject')) {
        debugPrint('⚠️ Widget inspector error ignorado (Flutter Web bug conocido)');
        return;
      }
      // Mostrar otros errores normalmente
      FlutterError.presentError(details);
    };
  }

  // Inicializar locale español para fechas
  await initializeDateFormatting('es_ES');

  // Inicializar Supabase
  await Supabase.initialize(
    url: SupabaseOptions.dev.url,
    publishableKey: SupabaseOptions.dev.anonKey,
  );

  await initializeDependencies();

  // Las tablas maestras se cargan bajo demanda (con caché) tras el login:
  // precargarlas aquí, sin sesión, devolvía vacío por RLS y repetía peticiones.

  runApp(const App());
}
