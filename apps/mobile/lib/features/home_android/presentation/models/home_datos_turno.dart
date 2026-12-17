import '../../../registro_horario/presentation/bloc/registro_horario_state.dart';
import '../../../registro_horario/presentation/utils/turno_activo.dart';

/// Datos del turno que pinta la pantalla de Inicio
class HomeDatosTurno {
  const HomeDatosTurno({required this.activo, this.entrada, this.finPrevisto, this.matricula});

  factory HomeDatosTurno.desde(RegistroHorarioState state) {
    final bool activo = turnoActivoDe(state) ?? false;
    return switch (state) {
      RegistroHorarioLoadedWithContext() => HomeDatosTurno(
          activo: activo,
          // Entrada real de la jornada (salta los cambios de vehículo)
          entrada: activo ? state.entradaJornada?.fechaHora : null,
          finPrevisto: activo ? state.finPrevisto : null,
          matricula: state.vehiculo?.matricula,
        ),
      RegistroHorarioLoaded() => HomeDatosTurno(
          activo: activo,
          entrada: activo && state.ultimoRegistro?.tipo == 'entrada' ? state.ultimoRegistro?.fechaHora : null,
        ),
      _ => const HomeDatosTurno(activo: false),
    };
  }

  final bool activo;
  final DateTime? entrada;
  final DateTime? finPrevisto;
  final String? matricula;

  /// Minutos que lleva abierta la jornada después de la salida prevista
  ///
  /// `null` si no hay turno, no se conoce la salida o aún no ha llegado.
  int? minutosExcedido(DateTime ahora) {
    final DateTime? fin = finPrevisto;
    if (!activo || fin == null || !ahora.isAfter(fin)) {
      return null;
    }
    return ahora.difference(fin).inMinutes;
  }
}
