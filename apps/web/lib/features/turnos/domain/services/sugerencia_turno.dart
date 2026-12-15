import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Inicio y fin reales (en UTC) de un turno que empieza un día a una hora
/// y termina a otra (al día siguiente si cruza medianoche).
class TurnoFechas {
  const TurnoFechas._(this.inicio, this.fin);

  factory TurnoFechas.de(DateTime dia, String horaInicio, String horaFin) {
    final int mi = _minutos(horaInicio);
    final int mf = _minutos(horaFin);
    final DateTime base = DateTime(dia.year, dia.month, dia.day);
    final DateTime inicio = base.add(Duration(minutes: mi));
    final DateTime fin = base.add(Duration(days: mf <= mi ? 1 : 0, minutes: mf));
    return TurnoFechas._(inicio.toUtc(), fin.toUtc());
  }

  final DateTime inicio;
  final DateTime fin;

  /// Turno que termina al día siguiente (fin <= inicio en horas)
  static bool cruzaMedianoche(String horaInicio, String horaFin) => _minutos(horaFin) <= _minutos(horaInicio);

  static int _minutos(String hora) {
    final List<String> p = hora.split(':');
    final int h = p.isNotEmpty ? int.tryParse(p[0]) ?? 0 : 0;
    final int m = p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0;
    return h * 60 + m;
  }
}

/// Turno sugerido a partir del historial del personal
class SugerenciaTurno extends Equatable {
  const SugerenciaTurno({
    required this.tipoTurno,
    required this.horaInicio,
    required this.horaFin,
    required this.veces,
    required this.fechaUltima,
    this.idBase,
    this.idVehiculo,
    this.idDotacion,
    this.categoriaPersonal,
    this.idContrato,
    this.idPuesto,
    this.vehiculoOcupado = false,
  });

  factory SugerenciaTurno.desde(TurnoEntity t, {int veces = 1}) => SugerenciaTurno(
        tipoTurno: t.tipoTurno,
        horaInicio: _hhmm(t.horaInicio),
        horaFin: _hhmm(t.horaFin),
        veces: veces,
        fechaUltima: t.fechaInicio.toLocal(),
        idBase: t.idBase,
        idVehiculo: t.idVehiculo,
        idDotacion: t.idDotacion,
        categoriaPersonal: t.categoriaPersonal,
        idContrato: t.idContrato,
        idPuesto: t.idPuesto,
      );

  final TipoTurno tipoTurno;
  final String horaInicio;
  final String horaFin;
  final String? idBase;
  final String? idVehiculo;
  final String? idDotacion;
  final String? categoriaPersonal;
  final String? idContrato;

  /// Puesto del turno (categorías sin vehículo)
  final String? idPuesto;

  /// Nº de turnos del historial con esta misma combinación
  final int veces;

  /// Fecha (local) del turno más reciente con esta combinación
  final DateTime fechaUltima;

  /// El vehículo ya lo usa otra persona ese día en un horario solapado
  final bool vehiculoOcupado;

  /// Combinación que identifica la sugerencia (sin contrato ni fechas)
  String get huella =>
      huellaDe(tipoTurno, horaInicio, horaFin, idBase, idVehiculo, idDotacion, categoriaPersonal, idPuesto);

  /// Vehículo a asignar: ninguno si está ocupado
  String? get idVehiculoLibre => vehiculoOcupado ? null : idVehiculo;

  SugerenciaTurno conVehiculoOcupado({required bool ocupado}) => SugerenciaTurno(
        tipoTurno: tipoTurno,
        horaInicio: horaInicio,
        horaFin: horaFin,
        veces: veces,
        fechaUltima: fechaUltima,
        idBase: idBase,
        idVehiculo: idVehiculo,
        idDotacion: idDotacion,
        categoriaPersonal: categoriaPersonal,
        idContrato: idContrato,
        idPuesto: idPuesto,
        vehiculoOcupado: ocupado,
      );

  static String huellaDe(
    TipoTurno tipo,
    String horaInicio,
    String horaFin,
    String? idBase,
    String? idVehiculo,
    String? idDotacion,
    String? categoria, [
    String? idPuesto,
  ]) =>
      '${tipo.name}|${_hhmm(horaInicio)}|${_hhmm(horaFin)}|$idBase|$idVehiculo|$idDotacion|$categoria|$idPuesto';

  static String _hhmm(String hora) => hora.length > 5 ? hora.substring(0, 5) : hora;

  @override
  List<Object?> get props => <Object?>[huella, idContrato, veces, fechaUltima, vehiculoOcupado];
}

/// Sugerencias para un personal y un día: la habitual y la del último turno
class SugerenciasTurno extends Equatable {
  const SugerenciasTurno({this.habitual, this.ultimo, this.total = 0});

  static const SugerenciasTurno vacia = SugerenciasTurno();

  /// Combinación con más puntos (frecuencia + mismo día de la semana + recencia)
  final SugerenciaTurno? habitual;

  /// Último turno realizado, solo si es distinto del habitual
  final SugerenciaTurno? ultimo;

  /// Turnos analizados del historial
  final int total;

  bool get vacio => habitual == null;

  @override
  List<Object?> get props => <Object?>[habitual, ultimo, total];
}
