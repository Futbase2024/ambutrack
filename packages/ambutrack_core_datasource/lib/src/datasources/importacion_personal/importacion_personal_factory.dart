import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_importacion_personal_datasource.dart';
import 'importacion_personal_contract.dart';

/// Factory del datasource de importación de personal
class ImportacionPersonalDataSourceFactory {
  static ImportacionPersonalDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseImportacionPersonalDataSource(supabase: supabase);
  }
}
