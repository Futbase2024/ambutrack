import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Cupos anuales de días por motivo (vacaciones, asuntos propios...)
abstract class CuposAusenciaRepository {
  /// Saldo por motivo con cupo de un trabajador y año
  Future<List<SaldoAusenciaEntity>> getSaldos({required String personalId, required int anio});

  /// Crea o actualiza el ajuste del trabajador para ese motivo y año
  Future<CupoAusenciaPersonalEntity> guardarCupo(CupoAusenciaPersonalEntity cupo);

  /// Quita el ajuste: vuelve a valer el valor por defecto de la empresa
  Future<void> eliminarCupo({required String personalId, required String idTipoAusencia, required int anio});
}
