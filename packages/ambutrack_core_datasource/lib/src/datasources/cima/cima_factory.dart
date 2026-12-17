import 'package:supabase_flutter/supabase_flutter.dart';

import 'cima_contract.dart';
import 'implementations/supabase/supabase_cima_datasource.dart';

/// Factory del datasource de CIMA (AEMPS)
class CimaDataSourceFactory {
  static CimaDataSource createSupabase({SupabaseClient? supabase}) => SupabaseCimaDataSource(supabase: supabase);
}
