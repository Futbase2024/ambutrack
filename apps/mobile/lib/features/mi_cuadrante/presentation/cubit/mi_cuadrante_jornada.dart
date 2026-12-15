import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Entrada y salida reales de un turno (salida null = sin cerrar).
/// Si al cerrar se declaró otra hora de salida (olvido de fichaje), [salida]
/// es la declarada y [salidaDeclarada] es true
class FichajeTurno extends Equatable {
  const FichajeTurno({required this.entrada, this.salida, this.salidaDeclarada = false});

  final DateTime entrada;
  final DateTime? salida;
  final bool salidaDeclarada;

  Duration? get duracion {
    final DateTime? s = salida;
    return s?.difference(entrada);
  }

  @override
  List<Object?> get props => <Object?>[entrada, salida, salidaDeclarada];
}

/// Periodo sin trabajar por un motivo (baja, asuntos propios, vacaciones...)
/// con fechas a 00:00 local, ambas inclusive
class PeriodoAusencia extends Equatable {
  const PeriodoAusencia({required this.desde, required this.hasta, required this.motivo});

  final DateTime desde;
  final DateTime hasta;
  final String motivo;

  bool contiene(DateTime dia) => !dia.isBefore(desde) && !dia.isAfter(hasta);

  @override
  List<Object?> get props => <Object?>[desde, hasta, motivo];
}

/// Margen para aceptar una entrada fichada antes de la hora de inicio
const Duration margenEntradaAnticipada = Duration(hours: 3);

/// Asocia a cada turno (por id) la primera entrada fichada dentro de su franja
/// y la salida que la sigue. [salidasDeclaradas] (id del fichaje de entrada →
/// hora declarada al cerrar) sustituye a la hora del fichaje de salida
Map<String, FichajeTurno> emparejarFichajes(
  List<TurnoEntity> turnos,
  List<RegistroHorarioEntity> registros, {
  Map<String, DateTime> salidasDeclaradas = const <String, DateTime>{},
}) {
  final List<RegistroHorarioEntity> orden = registros.where((RegistroHorarioEntity r) => r.activo).toList()
    ..sort((RegistroHorarioEntity a, RegistroHorarioEntity b) => a.fechaHora.compareTo(b.fechaHora));
  final List<FichajeTurno> pares = <FichajeTurno>[];
  for (int i = 0; i < orden.length; i++) {
    if (orden[i].tipo.toLowerCase() != 'entrada') {
      continue;
    }
    final RegistroHorarioEntity? siguiente = i + 1 < orden.length ? orden[i + 1] : null;
    final bool cierra = siguiente != null && siguiente.tipo.toLowerCase() == 'salida';
    final DateTime? declarada = salidasDeclaradas[orden[i].id];
    pares.add(FichajeTurno(
      entrada: orden[i].fechaHora.toLocal(),
      salida: declarada?.toLocal() ?? (cierra ? siguiente.fechaHora.toLocal() : null),
      salidaDeclarada: declarada != null,
    ));
  }
  final Map<String, FichajeTurno> porTurno = <String, FichajeTurno>{};
  final Set<FichajeTurno> usados = <FichajeTurno>{};
  for (final TurnoEntity t in turnos) {
    final DateTime desde = t.inicioReal.subtract(margenEntradaAnticipada);
    for (final FichajeTurno p in pares) {
      if (!usados.contains(p) && !p.entrada.isBefore(desde) && p.entrada.isBefore(t.finReal)) {
        porTurno[t.id] = p;
        usados.add(p);
        break;
      }
    }
  }
  return porTurno;
}

/// Horas de salida declaradas al cerrar turno, por id del fichaje de entrada
Map<String, DateTime> salidasDeclaradasDe(List<InicioTurnoEntity> inicios) => <String, DateTime>{
      for (final InicioTurnoEntity i in inicios)
        if (i.registroEntradaId case final String id)
          if (i.horaSalidaDeclarada case final DateTime h) id: h,
    };

/// Ausencias y vacaciones aprobadas convertidas en periodos con su motivo
List<PeriodoAusencia> periodosAusencia({
  required List<AusenciaEntity> ausencias,
  required List<VacacionesEntity> vacaciones,
  required List<TipoAusenciaEntity> tipos,
}) {
  final Map<String, String> nombres = <String, String>{
    for (final TipoAusenciaEntity t in tipos) t.id: t.nombre,
  };
  return <PeriodoAusencia>[
    for (final AusenciaEntity a in ausencias)
      if (a.activo && a.isAprobada)
        PeriodoAusencia(
          desde: _fecha(a.fechaInicio),
          hasta: _fecha(a.fechaFin),
          motivo: nombres[a.idTipoAusencia] ?? 'Ausencia',
        ),
    for (final VacacionesEntity v in vacaciones)
      if (v.activo && v.estado.toLowerCase() == 'aprobada')
        PeriodoAusencia(desde: _fecha(v.fechaInicio), hasta: _fecha(v.fechaFin), motivo: 'Vacaciones'),
  ];
}

/// Motivo de ausencia del [dia] (00:00 local) o null si no hay ninguno
String? motivoAusenciaEn(List<PeriodoAusencia> periodos, DateTime dia) {
  for (final PeriodoAusencia p in periodos) {
    if (p.contiene(dia)) {
      return p.motivo;
    }
  }
  return null;
}

/// Las fechas de ausencia se guardan como día (00:00 UTC): se toma el día tal cual
DateTime _fecha(DateTime d) => DateTime(d.year, d.month, d.day);
