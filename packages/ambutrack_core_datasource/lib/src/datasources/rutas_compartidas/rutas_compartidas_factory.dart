import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_rutas_compartidas_datasource.dart';
import 'rutas_compartidas_contract.dart';

/// Factory de [RutasCompartidasDataSource]
class RutasCompartidasDataSourceFactory {
  const RutasCompartidasDataSourceFactory._();

  static RutasCompartidasDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseRutasCompartidasDataSource(supabase: supabase);
  }
}
