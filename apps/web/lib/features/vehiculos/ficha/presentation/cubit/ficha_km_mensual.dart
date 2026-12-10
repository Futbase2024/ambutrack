import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Kilómetros y litros repostados en un mes
class KmMensual {
  const KmMensual({required this.mes, required this.km, required this.litros});

  /// Primer día del mes
  final DateTime mes;
  final double km;
  final double litros;

  /// Consumo medio del mes (L/100 km), null si no hubo kilómetros
  double? get consumoL100 => km > 0 && litros > 0 ? litros / km * 100 : null;
}

/// Serie de los últimos [meses] meses (incluido el actual) a partir de los repostajes.
///
/// Los km de cada repostaje son los recorridos desde el anterior; si el registro
/// no los trae se calculan con la diferencia de odómetro.
List<KmMensual> kmUltimosMeses(List<ConsumoCombustibleEntity> consumos, DateTime ahora, {int meses = 6}) {
  final List<ConsumoCombustibleEntity> orden = List<ConsumoCombustibleEntity>.of(consumos)
    ..sort((ConsumoCombustibleEntity a, ConsumoCombustibleEntity b) => a.fecha.compareTo(b.fecha));
  final Map<DateTime, double> km = <DateTime, double>{};
  final Map<DateTime, double> litros = <DateTime, double>{};
  double? odometroAnterior;
  for (final ConsumoCombustibleEntity c in orden) {
    final double? diferencia = odometroAnterior == null ? null : c.kmVehiculo - odometroAnterior;
    final double recorridos = c.kmRecorridosDesdeUltimo ?? (diferencia != null && diferencia > 0 ? diferencia : 0);
    final DateTime mes = DateTime(c.fecha.year, c.fecha.month);
    km[mes] = (km[mes] ?? 0) + recorridos;
    litros[mes] = (litros[mes] ?? 0) + c.litros;
    odometroAnterior = c.kmVehiculo;
  }
  return <KmMensual>[
    for (int i = meses - 1; i >= 0; i--)
      () {
        final DateTime mes = DateTime(ahora.year, ahora.month - i);
        return KmMensual(mes: mes, km: km[mes] ?? 0, litros: litros[mes] ?? 0);
      }(),
  ];
}

/// Consumo medio de toda la serie (L/100 km)
double? consumoMedio(List<KmMensual> serie) {
  final double km = serie.fold<double>(0, (double s, KmMensual m) => s + m.km);
  final double litros = serie.fold<double>(0, (double s, KmMensual m) => s + m.litros);
  return km > 0 && litros > 0 ? litros / km * 100 : null;
}
