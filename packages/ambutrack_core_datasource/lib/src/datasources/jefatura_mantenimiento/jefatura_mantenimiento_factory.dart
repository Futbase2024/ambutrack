import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_jefatura_mantenimiento_datasource.dart';
import 'jefatura_mantenimiento_contract.dart';

/// Factory del datasource del modo Jefe de Mantenimiento
class JefaturaMantenimientoDataSourceFactory {
  static JefaturaMantenimientoDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseJefaturaMantenimientoDataSource(supabase: supabase);
  }
}
