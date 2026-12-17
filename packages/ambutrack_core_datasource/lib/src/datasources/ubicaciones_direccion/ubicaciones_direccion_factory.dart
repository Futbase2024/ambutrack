import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_ubicaciones_direccion_datasource.dart';
import 'ubicaciones_direccion_contract.dart';

/// Factory de [UbicacionesDireccionDataSource]
class UbicacionesDireccionDataSourceFactory {
  const UbicacionesDireccionDataSourceFactory._();

  static UbicacionesDireccionDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseUbicacionesDireccionDataSource(supabase: supabase);
  }
}
