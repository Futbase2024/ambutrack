import 'package:intl/intl.dart';

import '../../../registro_horario/domain/services/calculador_avisos_jornada.dart';
import 'home_datos_turno.dart';

/// Tipo de tarea pendiente que se avisa en el panel de Inicio
enum TipoPendienteInicio { turnoSinIniciar, turnoSinCerrar, turnoExcedido, checklistPreServicio }

/// Tarea pendiente del trabajador: se muestra en "Pendientes de hoy"
class PendienteInicio {
  const PendienteInicio({required this.tipo, required this.titulo, required this.detalle, required this.ruta});

  final TipoPendienteInicio tipo;
  final String titulo;
  final String detalle;

  /// Pantalla donde se resuelve
  final String ruta;

  static const String _rutaFichaje = '/registro-horario';
  static const String _rutaChecklist = '/checklist-ambulancia';

  /// Pendientes en orden de prioridad (vacío si todo está al día)
  ///
  /// - Sin turno → solo "turno sin iniciar".
  /// - Turno abierto desde un día anterior y pasada su salida prevista →
  ///   "turno sin cerrar" (olvidó fichar la salida); tapa el checklist.
  /// - Turno de hoy y pasada su salida prevista → "turno excedido"; tapa el
  ///   checklist (ya no tiene sentido revisar el vehículo).
  /// - Con turno, perfil de ambulancia y [checklistHecho] == false →
  ///   checklist pre-servicio. `null` = sin vehículo o aún no se sabe.
  static List<PendienteInicio> calcular({
    required HomeDatosTurno turno,
    required bool? checklistHecho,
    required bool oficina,
    required DateTime ahora,
  }) {
    if (!turno.activo) {
      return const <PendienteInicio>[
        PendienteInicio(
          tipo: TipoPendienteInicio.turnoSinIniciar,
          titulo: 'Turno sin iniciar',
          detalle: 'Ficha la entrada para ver tus servicios, tu vehículo y tus trámites.',
          ruta: _rutaFichaje,
        ),
      ];
    }
    final DateTime? entrada = turno.entrada?.toLocal();
    if (entrada != null && _sinCerrar(entrada, turno.finPrevisto?.toLocal(), ahora)) {
      return <PendienteInicio>[
        PendienteInicio(
          tipo: TipoPendienteInicio.turnoSinCerrar,
          titulo: 'Turno del ${DateFormat('dd/MM').format(entrada)} sin cerrar',
          detalle: 'Fichaste la entrada a las ${DateFormat('HH:mm').format(entrada)} y no la salida. '
              'Finaliza la jornada indicando la hora real de salida.',
          ruta: _rutaFichaje,
        ),
      ];
    }
    final int? excedido = turno.minutosExcedido(ahora);
    final DateTime? fin = turno.finPrevisto?.toLocal();
    if (excedido != null && fin != null) {
      return <PendienteInicio>[
        PendienteInicio(
          tipo: TipoPendienteInicio.turnoExcedido,
          titulo: 'Tu turno terminó a las ${DateFormat('HH:mm').format(fin)}',
          detalle: 'Llevas ${CalculadorAvisosJornada.formatearMinutos(excedido)} fuera de horario. '
              'Si ya has terminado, finaliza la jornada.',
          ruta: _rutaFichaje,
        ),
      ];
    }
    if (!oficina && checklistHecho == false) {
      return const <PendienteInicio>[
        PendienteInicio(
          tipo: TipoPendienteInicio.checklistPreServicio,
          titulo: 'Checklist pre-servicio pendiente',
          detalle: 'Aún no se ha revisado hoy tu vehículo.',
          ruta: _rutaChecklist,
        ),
      ];
    }
    return const <PendienteInicio>[];
  }

  /// Entrada de un día anterior y ya pasada la salida prevista (si se conoce)
  static bool _sinCerrar(DateTime entrada, DateTime? finPrevisto, DateTime ahora) {
    final DateTime hoy = DateTime(ahora.year, ahora.month, ahora.day);
    if (!entrada.isBefore(hoy)) {
      return false;
    }
    return finPrevisto == null || ahora.isAfter(finPrevisto);
  }
}
