import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Festivo del calendario de la empresa (los anuales se repiten cada año)
class FestivoCalendario extends Equatable {
  const FestivoCalendario({
    required this.fecha,
    required this.nombre,
    this.anual = false,
    this.trasladaSiDomingo = false,
  });

  final DateTime fecha;
  final String nombre;
  final bool anual;

  /// Nacionales y regionales: si cae en domingo se disfruta el lunes
  final bool trasladaSiDomingo;

  bool coincide(DateTime dia) => ExcepcionFestivoEntity.festivoAplica(
    fecha: fecha,
    anual: anual,
    trasladaSiDomingo: trasladaSiDomingo,
    dia: dia,
  );

  @override
  List<Object?> get props => <Object?>[fecha, nombre, anual, trasladaSiDomingo];
}

/// Solo las excepciones activas de tipo FESTIVO (igual que el calendario laboral web)
List<FestivoCalendario> festivosDe(List<ExcepcionFestivoEntity> excepciones) => <FestivoCalendario>[
  for (final ExcepcionFestivoEntity e in excepciones)
    if (e.esFestivoActivo)
      FestivoCalendario(
        fecha: DateTime(e.fecha.year, e.fecha.month, e.fecha.day),
        nombre: e.nombre,
        anual: e.repetirAnualmente,
        trasladaSiDomingo: e.seTrasladaSiDomingo,
      ),
];

String? nombreFestivo(List<FestivoCalendario> festivos, DateTime dia) {
  for (final FestivoCalendario f in festivos) {
    if (f.coincide(dia)) {
      return f.nombre;
    }
  }
  return null;
}

/// Sábados, domingos y festivos no hay mañana/tarde/noche: el turno es una guardia
bool diaDeGuardia(DateTime dia, List<FestivoCalendario> festivos) =>
    dia.weekday == DateTime.saturday || dia.weekday == DateTime.sunday || nombreFestivo(festivos, dia) != null;
