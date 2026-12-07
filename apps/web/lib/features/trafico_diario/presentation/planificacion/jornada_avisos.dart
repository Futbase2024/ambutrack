import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_resumen.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';

enum NivelAviso { critico, aviso, info }

/// Aviso de la jornada del conductor
class AvisoJornada {
  const AvisoJornada(this.nivel, this.texto);

  final NivelAviso nivel;
  final String texto;
}

/// Reúne los avisos de la jornada: conflictos de la planificación, presencia,
/// vehículo, checklist, mantenimiento y GPS. Sin interfaz.
abstract final class JornadaAvisos {
  /// Minutos sin posición GPS a partir de los que se avisa (estando en turno)
  static const int minutosGpsSinSenal = 15;

  static String _hhmm(DateTime? d) =>
      d == null ? '--:--' : '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static List<AvisoJornada> calcular({
    required JornadaConductorResumen resumen,
    required PlanificacionAnalisis analisis,
    required DateTime ahora,
    JornadaExtras? extras,
  }) {
    final List<AvisoJornada> avisos = <AvisoJornada>[
      ..._conflictos(resumen, analisis),
      ..._presencia(resumen.recurso, ahora),
      if (extras != null) ..._extras(resumen.recurso, extras, ahora),
    ]..sort((AvisoJornada a, AvisoJornada b) => a.nivel.index - b.nivel.index);
    return avisos;
  }

  static List<AvisoJornada> _conflictos(JornadaConductorResumen resumen, PlanificacionAnalisis analisis) {
    final List<AvisoJornada> r = <AvisoJornada>[];
    for (final TrasladoEntity t in resumen.traslados) {
      for (final String texto in analisis.conflictos[t.id] ?? const <String>[]) {
        r.add(AvisoJornada(NivelAviso.critico, '${_hhmm(JornadaConductorResumen.horaProgramada(t))} · $texto'));
      }
      final int? retraso = JornadaConductorResumen.retrasoRecogida(t);
      if (retraso != null && retraso > 15) {
        r.add(
          AvisoJornada(
            NivelAviso.aviso,
            '${_hhmm(JornadaConductorResumen.horaProgramada(t))} · Llegó al origen $retraso min tarde',
          ),
        );
      }
    }
    return r;
  }

  static List<AvisoJornada> _presencia(RecursoTurno recurso, DateTime ahora) {
    final List<AvisoJornada> r = <AvisoJornada>[];
    if (recurso.fichajesCargados) {
      final PresenciaTurno p = recurso.presencia(ahora);
      switch (p.estado) {
        case EstadoPresencia.retraso:
          r.add(AvisoJornada(NivelAviso.critico, 'No ha fichado: lleva ${p.minutosRetraso ?? 0} min de retraso'));
        case EstadoPresencia.noFicho:
          r.add(const AvisoJornada(NivelAviso.critico, 'No fichó en todo el turno'));
        case EstadoPresencia.rechazado:
          r.add(const AvisoJornada(NivelAviso.critico, 'Inicio de turno rechazado'));
        case EstadoPresencia.pendienteValidar:
          r.add(const AvisoJornada(NivelAviso.aviso, 'Inicio de turno pendiente de validar'));
        case EstadoPresencia.enTurno || EstadoPresencia.sinFichar || EstadoPresencia.terminado:
          break;
      }
      final DateTime? entrada = recurso.fichaje?.entrada;
      final DateTime? inicio = recurso.inicio;
      if (entrada != null && inicio != null) {
        final int tarde = entrada.difference(inicio).inMinutes;
        if (tarde > PresenciaTurno.tolerancia.inMinutes) {
          r.add(AvisoJornada(NivelAviso.aviso, 'Fichó a las ${_hhmm(entrada)} ($tarde min tarde)'));
        }
      }
    }
    if (recurso.vehiculoCambiado) {
      r.add(
        AvisoJornada(
          NivelAviso.aviso,
          'Ha salido con ${recurso.fichaje?.matriculaReal ?? 'otro vehículo'} en lugar de ${recurso.matricula}',
        ),
      );
    }
    return r;
  }

  static List<AvisoJornada> _extras(RecursoTurno recurso, JornadaExtras e, DateTime ahora) {
    final bool trabajando = recurso.fichaje != null && recurso.fichaje!.cierre == null;
    final List<AvisoJornada> r = <AvisoJornada>[
      if (e.checklistConsultado && e.checklistHoy == null && trabajando)
        const AvisoJornada(NivelAviso.aviso, 'Checklist pre-servicio del vehículo sin hacer hoy'),
      for (final AlertaMantenimientoEntity a in e.alertasVehiculo)
        AvisoJornada(_nivel(a.severidad), textoAlerta(a)),
      if (e.contacto != null && e.contacto!.usuarioId == null)
        const AvisoJornada(NivelAviso.info, 'Sin usuario en la app: no recibe notificaciones'),
    ];
    final DateTime? ultimoGps = e.ultimaUbicacion?.timestamp.toLocal();
    if (trabajando) {
      if (ultimoGps == null) {
        r.add(const AvisoJornada(NivelAviso.info, 'Sin posición GPS del vehículo'));
      } else if (ahora.difference(ultimoGps).inMinutes > minutosGpsSinSenal) {
        r.add(AvisoJornada(NivelAviso.aviso, 'GPS sin señal desde las ${_hhmm(ultimoGps)}'));
      }
    }
    return r;
  }

  /// "ITV próxima a vencer (en 12 días)" sin repetir el tipo si ya viene en el detalle
  static String textoAlerta(AlertaMantenimientoEntity a) {
    final String tipo = a.tipo.displayName;
    final String base = a.detalle.toLowerCase().contains(tipo.toLowerCase()) ? a.detalle : '$tipo: ${a.detalle}';
    if (!a.esPlazo) {
      return base;
    }
    final String plazo = switch (a.dias) {
      0 => 'vence hoy',
      1 => 'vence mañana',
      > 1 => 'en ${a.dias} días',
      -1 => 'venció ayer',
      _ => 'vencido hace ${-a.dias} días',
    };
    return '$base ($plazo)';
  }

  static NivelAviso _nivel(SeveridadAlertaMantenimiento s) => switch (s) {
    SeveridadAlertaMantenimiento.critica => NivelAviso.critico,
    SeveridadAlertaMantenimiento.aviso => NivelAviso.aviso,
    SeveridadAlertaMantenimiento.info => NivelAviso.info,
  };
}
