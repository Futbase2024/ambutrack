import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/supabase/supabase_usuario_roles_datasource.dart';
import 'usuario_roles_contract.dart';

/// Factory del datasource de roles adicionales
class UsuarioRolesDataSourceFactory {
  static UsuarioRolesDataSource createSupabase({SupabaseClient? supabase}) {
    return SupabaseUsuarioRolesDataSource(supabase: supabase);
  }
}
