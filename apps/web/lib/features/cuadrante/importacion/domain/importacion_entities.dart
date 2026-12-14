import 'package:equatable/equatable.dart';

/// Contenido leído de la pestaña del cuadrante (sin interpretar los códigos)
class HojaCuadrante extends Equatable {
  const HojaCuadrante({
    required this.nombreHoja,
    required this.numeroDias,
    required this.filas,
    this.anio,
    this.mes,
    this.avisos = const <String>[],
  });

  final String nombreHoja;

  /// Año y mes detectados en el título ("ENERO 2027"). Null si no se encontró.
  final int? anio;
  final int? mes;

  /// Número de columnas de día encontradas (28-31)
  final int numeroDias;

  /// Personas con al menos un código en el mes
  final List<FilaCuadrante> filas;

  /// Avisos de la lectura por foto (imagen cortada, borrosa...). Vacío con Excel.
  final List<String> avisos;

  /// Días con lectura dudosa en toda la hoja
  int get totalDudosos => filas.fold<int>(0, (int n, FilaCuadrante f) => n + f.diasDudosos.length);

  @override
  List<Object?> get props => <Object?>[nombreHoja, anio, mes, numeroDias, filas, avisos];
}

/// Una persona de la hoja con el código de cada día
class FilaCuadrante extends Equatable {
  const FilaCuadrante({
    required this.filaExcel,
    required this.nombre,
    required this.codigos,
    this.diasDudosos = const <int>{},
  });

  /// Número de fila en el Excel (1 = primera), para mostrar al usuario
  final int filaExcel;

  /// Nombre tal cual aparece en la hoja
  final String nombre;

  /// Día del mes (1..31) → código normalizado. Los días libres no aparecen.
  final Map<int, String> codigos;

  /// Días cuya lectura por foto no es segura (siempre vacío con Excel)
  final Set<int> diasDudosos;

  @override
  List<Object?> get props => <Object?>[filaExcel, nombre, codigos, diasDudosos];
}

/// Resultado de interpretar el código de una celda
sealed class CeldaTraducida extends Equatable {
  const CeldaTraducida();
}

/// Turno con su plantilla
class CeldaTurno extends CeldaTraducida {
  const CeldaTurno({required this.plantillaId, required this.codigo});

  final String plantillaId;
  final String codigo;

  @override
  List<Object?> get props => <Object?>[plantillaId, codigo];
}

/// Ausencia (baja, vacaciones, asuntos propios...)
class CeldaAusencia extends CeldaTraducida {
  const CeldaAusencia({required this.tipoAusenciaId, required this.codigo, this.anioImputacion});

  final String tipoAusenciaId;
  final String codigo;

  /// Año del cupo al que se descuenta (celdas "2026", "2027"). Null = año de la fecha.
  final int? anioImputacion;

  @override
  List<Object?> get props => <Object?>[tipoAusenciaId, codigo, anioImputacion];
}

/// Día libre (celda vacía)
class CeldaLibre extends CeldaTraducida {
  const CeldaLibre();

  @override
  List<Object?> get props => <Object?>[];
}

/// Código que no corresponde a ninguna plantilla ni tipo de ausencia
class CeldaDesconocida extends CeldaTraducida {
  const CeldaDesconocida(this.codigo);

  final String codigo;

  @override
  List<Object?> get props => <Object?>[codigo];
}

/// Turno listo para enviar a la RPC
class TurnoPropuesto extends Equatable {
  const TurnoPropuesto({
    required this.personalId,
    required this.fecha,
    required this.plantillaId,
    required this.codigo,
  });

  final String personalId;
  final DateTime fecha;
  final String plantillaId;
  final String codigo;

  /// [idVehiculo]: vehículo elegido para la persona en el paso "Vehículos" (null = sin vehículo)
  Map<String, dynamic> toRpcJson({String? idVehiculo}) => <String, dynamic>{
    'id_personal': personalId,
    'fecha': fechaIso(fecha),
    'plantilla_id': plantillaId,
    'id_vehiculo': ?idVehiculo,
  };

  @override
  List<Object?> get props => <Object?>[personalId, fecha, plantillaId, codigo];
}

/// Ausencia agrupada en un rango de días seguidos
class AusenciaPropuesta extends Equatable {
  const AusenciaPropuesta({
    required this.personalId,
    required this.tipoAusenciaId,
    required this.codigo,
    required this.fechaInicio,
    required this.fechaFin,
    this.anioImputacion,
  });

  final String personalId;
  final String tipoAusenciaId;
  final String codigo;
  final DateTime fechaInicio;
  final DateTime fechaFin;
  final int? anioImputacion;

  int get dias => fechaFin.difference(fechaInicio).inDays + 1;

  Map<String, dynamic> toRpcJson() => <String, dynamic>{
    'id_personal': personalId,
    'id_tipo_ausencia': tipoAusenciaId,
    'fecha_inicio': fechaIso(fechaInicio),
    'fecha_fin': fechaIso(fechaFin),
    if (anioImputacion != null) 'anio_imputacion': anioImputacion,
  };

  @override
  List<Object?> get props => <Object?>[personalId, tipoAusenciaId, codigo, fechaInicio, fechaFin, anioImputacion];
}

/// Celda con código desconocido (para mostrarla en la vista previa)
class CeldaPendiente extends Equatable {
  const CeldaPendiente({required this.filaExcel, required this.nombre, required this.dia, required this.codigo});

  final int filaExcel;
  final String nombre;
  final int dia;
  final String codigo;

  @override
  List<Object?> get props => <Object?>[filaExcel, nombre, dia, codigo];
}

/// Resultado completo que se enviará a la importación
class PropuestaImportacion extends Equatable {
  const PropuestaImportacion({
    required this.anio,
    required this.mes,
    required this.personalIds,
    required this.turnos,
    required this.ausencias,
    required this.desconocidas,
  });

  final int anio;
  final int mes;
  final List<String> personalIds;
  final List<TurnoPropuesto> turnos;
  final List<AusenciaPropuesta> ausencias;
  final List<CeldaPendiente> desconocidas;

  bool get tieneDesconocidas => desconocidas.isNotEmpty;

  @override
  List<Object?> get props => <Object?>[anio, mes, personalIds, turnos, ausencias, desconocidas];
}

/// Fecha en formato 'YYYY-MM-DD'
String fechaIso(DateTime fecha) {
  final String m = fecha.month.toString().padLeft(2, '0');
  final String d = fecha.day.toString().padLeft(2, '0');
  return '${fecha.year}-$m-$d';
}
