import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

enum MiCuadranteStatus { cargando, listo, error }

/// Estado de "Mi cuadrante": turnos ordenados por fecha de inicio
class MiCuadranteState extends Equatable {
  const MiCuadranteState({
    this.status = MiCuadranteStatus.cargando,
    this.turnos = const <TurnoEntity>[],
    this.error,
  });

  final MiCuadranteStatus status;
  final List<TurnoEntity> turnos;
  final String? error;

  /// Turnos agrupados por día de inicio (claves en orden cronológico)
  Map<DateTime, List<TurnoEntity>> get porDia {
    final Map<DateTime, List<TurnoEntity>> dias = <DateTime, List<TurnoEntity>>{};
    for (final TurnoEntity t in turnos) {
      final DateTime dia = DateTime(t.fechaInicio.year, t.fechaInicio.month, t.fechaInicio.day);
      dias.putIfAbsent(dia, () => <TurnoEntity>[]).add(t);
    }
    return dias;
  }

  MiCuadranteState copyWith({MiCuadranteStatus? status, List<TurnoEntity>? turnos, String? error}) {
    return MiCuadranteState(status: status ?? this.status, turnos: turnos ?? this.turnos, error: error);
  }

  @override
  List<Object?> get props => <Object?>[status, turnos, error];
}
