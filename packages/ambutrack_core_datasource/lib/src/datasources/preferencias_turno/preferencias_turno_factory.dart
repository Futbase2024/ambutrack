import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_preferencias_turno_datasource.dart';
import 'preferencias_turno_contract.dart';

/// Factory de [PreferenciasTurnoDataSource]
class PreferenciasTurnoDataSourceFactory {
  const PreferenciasTurnoDataSourceFactory._();

  static PreferenciasTurnoDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabasePreferenciasTurnoDataSource(supabase: supabase);
  }
}
