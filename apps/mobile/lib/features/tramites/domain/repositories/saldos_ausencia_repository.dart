import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Saldos anuales por motivo, días laborables y festivos de la empresa
abstract class SaldosAusenciaRepository {
  /// Saldos del usuario actual en el año indicado (por defecto el actual)
  Future<List<SaldoAusenciaEntity>> getSaldos({int? anio});

  /// Días laborables (L-V sin festivos de la empresa) entre dos fechas incluidas
  Future<int> diasLaborables(DateTime desde, DateTime hasta);

  /// Festivos activos de la empresa (incluye los que se repiten cada año)
  Future<List<ExcepcionFestivoEntity>> getFestivos();
}
