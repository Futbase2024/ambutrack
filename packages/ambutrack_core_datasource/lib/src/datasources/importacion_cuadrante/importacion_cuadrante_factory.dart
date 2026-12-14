import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_importacion_cuadrante_datasource.dart';
import 'importacion_cuadrante_contract.dart';

/// Factory del datasource de importación del cuadrante
class ImportacionCuadranteDataSourceFactory {
  static ImportacionCuadranteDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseImportacionCuadranteDataSource(supabase: supabase);
  }
}
