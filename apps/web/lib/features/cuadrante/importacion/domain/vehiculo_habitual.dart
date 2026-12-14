import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Vehículo que una persona ha llevado más en sus turnos anteriores
class VehiculoHabitual extends Equatable {
  const VehiculoHabitual({
    required this.idVehiculo,
    required this.turnos,
    required this.total,
    this.otros = const <String>[],
  });

  final String idVehiculo;

  /// Turnos con [idVehiculo]
  final int turnos;

  /// Turnos con vehículo analizados
  final int total;

  /// Otros vehículos que ha llevado, del más al menos usado
  final List<String> otros;

  @override
  List<Object?> get props => <Object?>[idVehiculo, turnos, total, otros];
}

/// Calcula el vehículo habitual de cada persona a partir de sus turnos anteriores
class CalculadorVehiculoHabitual {
  const CalculadorVehiculoHabitual();

  /// Días de historial que se miran antes del mes que se importa
  static const int diasHistorial = 60;

  /// El más usado; si empatan, el que llevó más recientemente
  Map<String, VehiculoHabitual> calcular(List<TurnoVehiculoEntity> turnos) {
    final Map<String, Map<String, _Uso>> porPersona = <String, Map<String, _Uso>>{};
    for (final TurnoVehiculoEntity t in turnos) {
      if (t.idPersonal.isEmpty || t.idVehiculo.isEmpty) {
        continue;
      }
      porPersona
          .putIfAbsent(t.idPersonal, () => <String, _Uso>{})
          .update(t.idVehiculo, (_Uso u) => u.sumar(t.fechaInicio), ifAbsent: () => _Uso(1, t.fechaInicio));
    }
    return <String, VehiculoHabitual>{
      for (final MapEntry<String, Map<String, _Uso>> p in porPersona.entries) p.key: _habitual(p.value),
    };
  }

  VehiculoHabitual _habitual(Map<String, _Uso> usos) {
    final List<MapEntry<String, _Uso>> orden = usos.entries.toList()
      ..sort((MapEntry<String, _Uso> a, MapEntry<String, _Uso> b) {
        final int porVeces = b.value.veces.compareTo(a.value.veces);
        return porVeces != 0 ? porVeces : b.value.ultimo.compareTo(a.value.ultimo);
      });
    return VehiculoHabitual(
      idVehiculo: orden.first.key,
      turnos: orden.first.value.veces,
      total: usos.values.fold<int>(0, (int n, _Uso u) => n + u.veces),
      otros: orden.skip(1).map((MapEntry<String, _Uso> e) => e.key).toList(),
    );
  }
}

class _Uso {
  const _Uso(this.veces, this.ultimo);

  final int veces;
  final DateTime ultimo;

  _Uso sumar(DateTime fecha) => _Uso(veces + 1, fecha.isAfter(ultimo) ? fecha : ultimo);
}
