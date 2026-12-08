import 'package:equatable/equatable.dart';

/// Motivo por el que se finaliza la jornada después de la hora prevista
enum MotivoExcesoJornada {
  servicioEnCurso('servicio_en_curso', 'Servicio en curso / traslado'),
  relevoTarde('relevo_tarde', 'Relevo con retraso'),
  olvidoFichar('olvido_fichar', 'Olvidé fichar la salida'),
  otro('otro', 'Otro');

  const MotivoExcesoJornada(this.value, this.label);

  final String value;
  final String label;

  static MotivoExcesoJornada? fromString(String? value) {
    for (final MotivoExcesoJornada m in MotivoExcesoJornada.values) {
      if (m.value == value) {
        return m;
      }
    }
    return null;
  }
}

/// Configuración de avisos de exceso de jornada de la empresa
///
/// RPC `fn_config_jornada` (`empresas.configuracion->'jornada'` con valores por defecto).
class ConfigJornadaEntity extends Equatable {
  const ConfigJornadaEntity({
    this.intervaloMin = 15,
    this.maxAvisos = 6,
    this.avisoPrevioMin = 10,
    this.toleranciaMin = 10,
    this.avisoCoordinacionMin = 90,
  });

  /// Cada cuántos minutos se repite el aviso una vez pasada la hora de salida
  final int intervaloMin;

  /// Número máximo de avisos locales tras la hora de salida
  final int maxAvisos;

  /// Minutos antes de la salida para el aviso previo (0 = sin aviso previo)
  final int avisoPrevioMin;

  /// Minutos de exceso a partir de los cuales se pide el motivo al finalizar
  final int toleranciaMin;

  /// Minutos de exceso a partir de los cuales el servidor avisa a coordinación
  final int avisoCoordinacionMin;

  @override
  List<Object?> get props => <Object?>[intervaloMin, maxAvisos, avisoPrevioMin, toleranciaMin, avisoCoordinacionMin];
}
