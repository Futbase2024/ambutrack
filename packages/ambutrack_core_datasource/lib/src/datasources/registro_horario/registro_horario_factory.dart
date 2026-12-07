import 'package:supabase_flutter/supabase_flutter.dart';

import 'implementations/implementations.dart';
import 'registro_horario_contract.dart';

/// Factory para crear instancias de [RegistroHorarioDataSource] (Supabase)
class RegistroHorarioDataSourceFactory {
  /// Crea un datasource de Supabase
  ///
  /// [supabase] cliente opcional (por defecto `Supabase.instance.client`)
  /// [tableName] tabla de registros (por defecto `registros_horarios`)
  static RegistroHorarioDataSource createSupabase({
    SupabaseClient? supabase,
    String tableName = 'registros_horarios',
  }) {
    if (tableName.isEmpty) {
      throw ArgumentError('El nombre de la tabla de Supabase no puede estar vacío');
    }
    return SupabaseRegistroHorarioDataSource(
      supabase: supabase,
      tableName: tableName,
    );
  }
}
