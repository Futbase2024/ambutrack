import 'package:supabase_flutter/supabase_flutter.dart';

import 'encuestas_satisfaccion_contract.dart';
import 'implementations/supabase/supabase_encuestas_satisfaccion_datasource.dart';

/// Factory del datasource de encuestas de satisfacción del paciente
class EncuestasSatisfaccionDataSourceFactory {
  static EncuestasSatisfaccionDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseEncuestasSatisfaccionDataSource(supabase: supabase);
  }
}
