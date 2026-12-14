import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

enum MiCuadranteStatus { cargando, listo, error }

/// Vista del cuadrante: una semana, un mes o un año
enum VistaCuadrante { semana, mes, anio }

/// Estado de "Mi cuadrante": periodo visible y sus turnos ordenados
class MiCuadranteState extends Equatable {
  MiCuadranteState({
    this.status = MiCuadranteStatus.cargando,
    this.vista = VistaCuadrante.semana,
    DateTime? ancla,
    this.turnos = const <TurnoEntity>[],
    this.proximo,
    this.error,
  }) : ancla = ancla ?? DateTime(2000);

  final MiCuadranteStatus status;
  final VistaCuadrante vista;

  /// Día de referencia del periodo visible (00:00 local)
  final DateTime ancla;

  /// Turnos que empiezan dentro del periodo visible
  final List<TurnoEntity> turnos;

  /// Turno en curso o siguiente (independiente del periodo visible)
  final TurnoEntity? proximo;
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

  MiCuadranteState copyWith({
    MiCuadranteStatus? status,
    VistaCuadrante? vista,
    DateTime? ancla,
    List<TurnoEntity>? turnos,
    TurnoEntity? proximo,
    String? error,
  }) {
    return MiCuadranteState(
      status: status ?? this.status,
      vista: vista ?? this.vista,
      ancla: ancla ?? this.ancla,
      turnos: turnos ?? this.turnos,
      proximo: proximo ?? this.proximo,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[status, vista, ancla, turnos, proximo, error];
}
