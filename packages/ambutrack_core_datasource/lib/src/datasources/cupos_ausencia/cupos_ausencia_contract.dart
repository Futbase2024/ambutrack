import 'entities/cupo_ausencia_personal_entity.dart';
import 'entities/saldo_ausencia_entity.dart';

/// Cupos anuales de días por motivo (vacaciones, asuntos propios...)
abstract class CuposAusenciaDataSource {
  /// Saldo por motivo con cupo. Sin [personalId] usa el usuario actual;
  /// sin [anio], el año en curso
  Future<List<SaldoAusenciaEntity>> getSaldos({String? personalId, int? anio});

  /// Ajustes de un trabajador para un año
  Future<List<CupoAusenciaPersonalEntity>> getCuposPersonal({required String personalId, required int anio});

  /// Crea o actualiza el ajuste (clave: trabajador + motivo + año)
  Future<CupoAusenciaPersonalEntity> guardarCupo(CupoAusenciaPersonalEntity cupo);

  /// Quita el ajuste: vuelve a valer el valor por defecto de la empresa
  Future<void> eliminarCupo({required String personalId, required String idTipoAusencia, required int anio});

  /// Días laborables (L-V sin festivos de la empresa) entre dos fechas incluidas
  Future<int> diasLaborables(DateTime desde, DateTime hasta);
}
