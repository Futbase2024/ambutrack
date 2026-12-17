import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Texto corto de un contrato para desplegables y filtros:
/// "1 · PROGRAMADO · H. PTO. REAL"
String contratoEtiqueta(ContratoEntity contrato, Map<String, String> hospitalesPorId) {
  final String? hospital = hospitalesPorId[contrato.hospitalId];
  return <String>[
    contrato.codigo,
    if (contrato.tipoContrato != null && contrato.tipoContrato!.isNotEmpty) contrato.tipoContrato!,
    if (hospital != null && hospital.isNotEmpty) hospital,
  ].join(' · ');
}

/// Indica si el contrato cubre la fecha indicada (activo y dentro de su periodo)
bool contratoCubreFecha(ContratoEntity contrato, DateTime fecha) {
  final DateTime dia = DateTime(fecha.year, fecha.month, fecha.day);
  final DateTime inicio = DateTime(contrato.fechaInicio.year, contrato.fechaInicio.month, contrato.fechaInicio.day);
  final DateTime? fin = contrato.fechaFin;
  return contrato.activo && !dia.isBefore(inicio) && (fin == null || !dia.isAfter(DateTime(fin.year, fin.month, fin.day)));
}
