import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_repuestos_taller_datasource.dart';
import 'repuestos_taller_contract.dart';

/// Factory del datasource del catálogo de repuestos del taller
class RepuestosTallerDataSourceFactory {
  static RepuestosTallerDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseRepuestosTallerDataSource(supabase: supabase);
  }
}
