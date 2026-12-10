import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import '../traslado_formato.dart';

/// Datos que pintan los avisos de traslado (paciente, fecha-hora, origen y destino)
///
/// Sale del traslado cargado o de la metadata de la notificación. Lo segundo hace
/// falta al desasignar: el conductor ya no puede leer el traslado (RLS).
class TrasladoResumen {
  const TrasladoResumen({this.paciente, this.fechaHora, this.origen, this.destino});

  factory TrasladoResumen.deTraslado(TrasladoEntity traslado) {
    return TrasladoResumen(
      paciente: traslado.pacienteNombre,
      fechaHora: TrasladoFormato.fechaYHora(traslado),
      origen: traslado.origenCompleto,
      destino: traslado.destinoCompleto,
    );
  }

  /// Metadata de `notificar_traslado_asignado` / `notificar_traslado_desadjudicado`
  factory TrasladoResumen.deNotificacion(NotificacionEntity notificacion) {
    final Map<String, dynamic> m = notificacion.metadata;
    String? texto(String clave) {
      final Object? valor = m[clave];
      return valor is String && valor.trim().isNotEmpty ? valor : null;
    }

    final String fechaHora = <String?>[texto('fecha'), texto('hora_programada')].whereType<String>().join(' - ');
    return TrasladoResumen(
      paciente: texto('paciente_nombre'),
      fechaHora: fechaHora.isEmpty ? null : fechaHora,
      origen: texto('origen'),
      destino: texto('destino'),
    );
  }

  final String? paciente;
  final String? fechaHora;
  final String? origen;
  final String? destino;
}
