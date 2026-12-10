import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_jefatura_personal_datasource.dart';
import 'jefatura_personal_contract.dart';

/// Factory del datasource del modo Jefe de Personal
class JefaturaPersonalDataSourceFactory {
  static JefaturaPersonalDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseJefaturaPersonalDataSource(supabase: supabase);
  }
}
