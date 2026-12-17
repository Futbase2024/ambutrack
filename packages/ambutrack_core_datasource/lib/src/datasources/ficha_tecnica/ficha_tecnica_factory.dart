import 'package:supabase_flutter/supabase_flutter.dart';

import 'ficha_tecnica_contract.dart';
import 'implementations/supabase/supabase_ficha_tecnica_datasource.dart';

/// Factory del datasource de lectura de fichas técnicas
class FichaTecnicaDataSourceFactory {
  static FichaTecnicaDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseFichaTecnicaDataSource(supabase: supabase);
  }
}
