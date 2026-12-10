import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_vehiculo_its_datasource.dart';
import 'vehiculo_its_contract.dart';

/// Factory del datasource de ITS (Inspección Técnico-Sanitaria)
class VehiculoItsDataSourceFactory {
  static VehiculoItsDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseVehiculoItsDataSource(supabase: supabase);
  }
}
