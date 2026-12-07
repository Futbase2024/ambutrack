import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_incidencias_traslado_datasource.dart';
import 'incidencias_traslado_contract.dart';

/// Factory de [IncidenciasTrasladoDataSource]
class IncidenciasTrasladoDataSourceFactory {
  const IncidenciasTrasladoDataSourceFactory._();

  static IncidenciasTrasladoDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseIncidenciasTrasladoDataSource(supabase: supabase);
  }
}
