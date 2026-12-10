import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_reposicion_datasource.dart';
import 'reposicion_contract.dart';

/// Factory del datasource de reposición de material
class ReposicionDataSourceFactory {
  static ReposicionDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseReposicionDataSource(supabase: supabase);
  }
}
