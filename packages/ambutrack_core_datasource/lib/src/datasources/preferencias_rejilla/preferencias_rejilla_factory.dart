import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_preferencias_rejilla_datasource.dart';
import 'preferencias_rejilla_contract.dart';

/// Factory de [PreferenciasRejillaDataSource]
class PreferenciasRejillaDataSourceFactory {
  const PreferenciasRejillaDataSourceFactory._();

  static PreferenciasRejillaDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabasePreferenciasRejillaDataSource(supabase: supabase);
  }
}
