import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import '../../servicios/domain/ruta_compartida_conductor.dart';

/// Margen en minutos a partir del cual la hora objetivo se avisa como "pronto"
const int kMinutosAvisoPronto = 10;

/// Cómo va el servicio sugerido respecto a su hora objetivo
enum UrgenciaAccion { holgada, pronto, tarde }

/// Acción que conviene hacer ahora y por qué
class SugerenciaAccion {
  const SugerenciaAccion({required this.traslado, required this.motivo, this.horaObjetivo});

  final TrasladoEntity traslado;

  /// Explicación corta para el conductor: "Cita 13:00", "Parada 3 de 5"…
  final String motivo;

  /// Hora con la que se compara (recogida o cita), con su fecha. Null = sin hora.
  final DateTime? horaObjetivo;

  /// Minutos hasta [horaObjetivo] (negativo = retraso). Null si no hay hora.
  int? minutosRestantes(DateTime ahora) => horaObjetivo?.difference(ahora).inMinutes;

  UrgenciaAccion? urgencia(DateTime ahora) {
    final int? m = minutosRestantes(ahora);
    if (m == null) return null;
    if (m < 0) return UrgenciaAccion.tarde;
    return m <= kMinutosAvisoPronto ? UrgenciaAccion.pronto : UrgenciaAccion.holgada;
  }
}

/// Decide cuál es la siguiente acción entre los servicios activos del conductor
///
/// Orden de preferencia:
/// 1. Ruta compartida: la siguiente parada aceptada por coordinación.
/// 2. Ya en destino (falta finalizar) o en origen (falta salir con el paciente).
/// 3. Pacientes a bordo: dejar primero al de cita (o recogida) más temprana.
/// 4. Pendientes de recoger: la recogida más próxima.
class SiguienteAccion {
  const SiguienteAccion._();

  static const Set<String> _porConfirmar = <String>{'pendiente', 'asignado', 'enviado'};

  /// Servicios en los que aún se puede avanzar de estado
  static bool accionable(TrasladoEntity t) => EstadoTraslado.fromValue(t.estado)?.estaEnCurso ?? false;

  /// Sugerencia para [traslados] (null si ninguno admite acción)
  static SugerenciaAccion? de(List<TrasladoEntity> traslados) {
    final List<TrasladoEntity> activos = traslados.where(accionable).toList();
    if (activos.isEmpty) return null;

    final RutaCompartidaConductor ruta = RutaCompartidaConductor.de(activos);
    final ParadaRutaConductor? parada = ruta.siguiente;
    if (parada != null) {
      final String accion = parada.esRecogida ? 'recoger' : 'dejar';
      return SugerenciaAccion(
        traslado: parada.traslado,
        motivo: 'Parada ${ruta.numeroDe(parada)} de ${ruta.paradas.length} de la ruta: $accion',
        horaObjetivo: _conFecha(parada.traslado, parada.hora),
      );
    }

    final TrasladoEntity? llegado = _primero(activos.where((TrasladoEntity t) => t.estado == 'en_destino'));
    if (llegado != null) {
      return SugerenciaAccion(traslado: llegado, motivo: 'En destino: falta finalizar');
    }
    final TrasladoEntity? enOrigen = _primero(activos.where((TrasladoEntity t) => t.estado == 'en_origen'));
    if (enOrigen != null) {
      return SugerenciaAccion(traslado: enOrigen, motivo: 'En origen: sal con el paciente');
    }

    final List<TrasladoEntity> aBordo = activos.where(RutaCompartidaConductor.recogido).toList()
      ..sort((TrasladoEntity a, TrasladoEntity b) => _comparar(_horaEntrega(a), _horaEntrega(b)));
    if (aBordo.isNotEmpty) {
      final TrasladoEntity t = aBordo.first;
      final DateTime? cita = _conFecha(t, t.horaCita);
      final String motivo = aBordo.length == 1
          ? (cita != null ? 'Cita ${_hhmm(cita)}' : 'Paciente a bordo')
          : (cita != null ? 'Dejar primero: cita ${_hhmm(cita)}' : 'Dejar primero: recogido antes');
      return SugerenciaAccion(traslado: t, motivo: motivo, horaObjetivo: cita);
    }

    final List<TrasladoEntity> porRecoger = activos.toList()
      ..sort((TrasladoEntity a, TrasladoEntity b) => _comparar(_horaRecogida(a), _horaRecogida(b)));
    final TrasladoEntity t = porRecoger.first;
    final DateTime? recogida = _horaRecogida(t);
    final String hora = recogida != null ? 'recogida ${_hhmm(recogida)}' : 'sin hora';
    return SugerenciaAccion(
      traslado: t,
      motivo: _porConfirmar.contains(t.estado) ? 'Confirma la recepción · $hora' : 'Próxima $hora',
      horaObjetivo: recogida,
    );
  }

  /// [traslados] con el sugerido delante; el resto mantiene su orden
  static List<TrasladoEntity> ordenar(List<TrasladoEntity> traslados, SugerenciaAccion? sugerencia) {
    if (sugerencia == null) return traslados;
    final String id = sugerencia.traslado.id;
    return <TrasladoEntity>[
      sugerencia.traslado,
      ...traslados.where((TrasladoEntity t) => t.id != id),
    ];
  }

  /// ¿Avanzar [t] a [siguiente] se salta el orden de la ruta compartida?
  static bool saltaRuta(TrasladoEntity t, EstadoTraslado siguiente, SugerenciaAccion? sugerencia) {
    if (sugerencia == null || sugerencia.traslado.id == t.id) return false;
    if (!t.enRutaCompartida || !sugerencia.traslado.enRutaCompartida) return false;
    // Solo las llegadas a una parada (origen o destino) siguen el orden de la ruta
    return siguiente == EstadoTraslado.enOrigen || siguiente == EstadoTraslado.enDestino;
  }

  static TrasladoEntity? _primero(Iterable<TrasladoEntity> it) => it.isEmpty ? null : it.first;

  static DateTime? _horaRecogida(TrasladoEntity t) {
    final DateTime? estimada = t.enRutaCompartida ? t.rutaHoraEstimada : null;
    return _conFecha(t, estimada ?? t.horaProgramada);
  }

  /// Cita si la hay; si no, la recogida (quien subió antes baja antes)
  static DateTime? _horaEntrega(TrasladoEntity t) => _conFecha(t, t.horaCita) ?? _horaRecogida(t);

  /// Las horas llegan sin fecha útil: se combinan con la fecha del traslado
  static DateTime? _conFecha(TrasladoEntity t, DateTime? h) {
    if (h == null) return null;
    final DateTime f = t.fecha ?? DateTime.now();
    return DateTime(f.year, f.month, f.day, h.hour, h.minute);
  }

  static int _comparar(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return a.compareTo(b);
  }

  static String _hhmm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
