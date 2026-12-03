import 'package:supabase_flutter/supabase_flutter.dart';

import 'alertas_mantenimiento_contract.dart';
import 'implementations/supabase/supabase_alertas_mantenimiento_datasource.dart';

/// Factory del datasource de alertas de mantenimiento
class AlertasMantenimientoDataSourceFactory {
  static AlertasMantenimientoDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseAlertasMantenimientoDataSource(supabase: supabase);
  }
}
