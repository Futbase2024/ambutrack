import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:equatable/equatable.dart';

/// Entidad que representa personal con sus turnos asignados
/// Usado en el cuadrante para mostrar personal y su planificación
class PersonalConTurnosEntity extends Equatable {
  const PersonalConTurnosEntity({
    required this.personal,
    required this.turnos,
    this.fichajes = const <RegistroHorarioEntity>[],
    this.puesto,
    this.nombresPuesto = const <String, String>{},
  });

  /// Información del personal
  final PersonalEntity personal;

  /// Lista de turnos asignados a este personal
  final List<TurnoEntity> turnos;

  /// Fichajes (entrada/salida) del personal en el rango del cuadrante
  final List<RegistroHorarioEntity> fichajes;

  /// Puesto de trabajo de la ficha (tpuestos.nombre)
  final String? puesto;

  /// Catálogo de puestos (id → nombre) para resolver el puesto de cada turno
  final Map<String, String> nombresPuesto;

  /// Puesto con el que trabaja en [turno]: el del turno o, si no tiene, el de la ficha
  String? puestoDe(TurnoEntity turno) => nombresPuesto[turno.idPuesto] ?? puesto;

  /// Obtiene turnos para una fecha específica
  List<TurnoEntity> getTurnosParaFecha(DateTime fecha) {
    final DateTime fechaSinHora = DateTime(fecha.year, fecha.month, fecha.day);

    return turnos.where((TurnoEntity turno) {
      // En hora local: un turno de las 00:00 se guarda a las 23:00 UTC del día anterior
      final DateTime inicio = turno.fechaInicio.toLocal();
      final DateTime fin = turno.fechaFin.toLocal();
      final DateTime inicioSinHora = DateTime(inicio.year, inicio.month, inicio.day);
      final DateTime finSinHora = DateTime(fin.year, fin.month, fin.day);

      // Un turno se muestra en una fecha si:
      // - La fecha está entre el inicio y el fin (inclusive)
      return !fechaSinHora.isBefore(inicioSinHora) && !fechaSinHora.isAfter(finSinHora);
    }).toList();
  }

  /// Verifica si tiene turno en una fecha específica
  bool tieneTurnoEn(DateTime fecha) {
    return getTurnosParaFecha(fecha).isNotEmpty;
  }

  /// Cuenta total de turnos asignados
  int get totalTurnos => turnos.length;

  @override
  List<Object?> get props => <Object?>[personal, turnos, fichajes, puesto];

  /// Copia con modificaciones
  PersonalConTurnosEntity copyWith({
    PersonalEntity? personal,
    List<TurnoEntity>? turnos,
    List<RegistroHorarioEntity>? fichajes,
  }) {
    return PersonalConTurnosEntity(
      personal: personal ?? this.personal,
      turnos: turnos ?? this.turnos,
      fichajes: fichajes ?? this.fichajes,
      puesto: puesto,
      nombresPuesto: nombresPuesto,
    );
  }
}
