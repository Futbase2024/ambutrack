import 'cupos_ausencia_contract.dart';
import 'implementations/supabase/supabase_cupos_ausencia_datasource.dart';

/// Factory de [CuposAusenciaDataSource]
class CuposAusenciaDataSourceFactory {
  const CuposAusenciaDataSourceFactory._();

  static CuposAusenciaDataSource createSupabase() => SupabaseCuposAusenciaDataSource();
}
