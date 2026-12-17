import 'package:supabase_flutter/supabase_flutter.dart';

import 'control_farmacia_contract.dart';
import 'implementations/supabase/supabase_control_farmacia_datasource.dart';

/// Factory del datasource del control de farmacia
class ControlFarmaciaDataSourceFactory {
  static ControlFarmaciaDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseControlFarmaciaDataSource(supabase: supabase);
  }
}
