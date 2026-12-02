import '../parte_diario/parte_diario_data.dart';

/// Fila diaria del registro de jornada (textos ya formateados)
class FilaRegistroJornada {
  const FilaRegistroJornada({
    required this.dia,
    required this.entrada,
    required this.salida,
    required this.horas,
    this.observaciones = '',
    this.festivo = false,
  });

  /// "Lun 01"
  final String dia;
  final String entrada;
  final String salida;
  final String horas;

  /// Ausencias, vacaciones, incidencias o "Corrección manual"
  final String observaciones;

  /// Sábado, domingo o festivo (fila sombreada)
  final bool festivo;
}

/// Registro mensual de jornada de una persona (art. 34.9 ET)
class RegistroJornadaData {
  const RegistroJornadaData({
    required this.empresa,
    required this.trabajador,
    required this.periodo,
    required this.filas,
    required this.totalHoras,
    this.dni = '',
    this.categoria = '',
    this.totalPlanificado = '',
    this.horasExtra = '',
  });

  final EmpresaParte empresa;
  final String trabajador;
  final String dni;
  final String categoria;

  /// "DICIEMBRE 2026"
  final String periodo;
  final List<FilaRegistroJornada> filas;
  final String totalHoras;
  final String totalPlanificado;
  final String horasExtra;
}
