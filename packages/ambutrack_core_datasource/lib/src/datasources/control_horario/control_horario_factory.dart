import 'package:supabase_flutter/supabase_flutter.dart';

import 'control_horario_contract.dart';
import 'implementations/supabase/supabase_control_horario_datasource.dart';

/// Factory del datasource de auditoría del control horario
class ControlHorarioDataSourceFactory {
  static ControlHorarioDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseControlHorarioDataSource(supabase: supabase);
  }
}
