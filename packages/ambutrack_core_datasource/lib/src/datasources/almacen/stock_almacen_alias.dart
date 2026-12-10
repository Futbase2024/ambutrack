import 'stock_contract.dart';
import 'stock_factory.dart';

/// Nombre público del datasource de stock de ALMACÉN.
///
/// `StockDataSource` del barrel es el de stock de VEHÍCULO; este alias evita el choque.
typedef StockAlmacenDataSource = StockDataSource;

/// Factory pública del stock de almacén
class StockAlmacenDataSourceFactory {
  static StockAlmacenDataSource createSupabase() => StockDataSourceFactory.createSupabase();
}
