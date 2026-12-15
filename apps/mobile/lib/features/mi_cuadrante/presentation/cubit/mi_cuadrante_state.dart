import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

import 'mi_cuadrante_guardias.dart';
import 'mi_cuadrante_jornada.dart';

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
    this.fichajes = const <String, FichajeTurno>{},
    this.sinFichaje = const <String>{},
    this.ausencias = const <PeriodoAusencia>[],
    this.festivos = const <FestivoCalendario>[],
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

  /// Entrada/salida reales por id de turno
  final Map<String, FichajeTurno> fichajes;

  /// Ids de turnos ya terminados sin ningún fichaje (vacío si no se pudieron cargar)
  final Set<String> sinFichaje;

  /// Ausencias y vacaciones aprobadas o pendientes (motivo de los días libres)
  final List<PeriodoAusencia> ausencias;

  /// Festivos de la empresa (sus turnos, como los de fin de semana, son guardias)
  final List<FestivoCalendario> festivos;
  final String? error;

  /// Nombre del festivo del [dia] o null
  String? festivoDe(DateTime dia) => nombreFestivo(festivos, dia);

  /// Sábado, domingo o festivo: los turnos de ese día son guardias
  bool esDiaDeGuardia(DateTime dia) => diaDeGuardia(dia, festivos);

  /// Motivo por el que no se trabaja el [dia] (baja, vacaciones...) o null
  String? motivoDe(DateTime dia) => motivoAusenciaEn(ausencias, dia);

  /// Solicitud de ausencia o vacaciones sin aprobar que cubre el [dia], o null
  String? pendienteDe(DateTime dia) => solicitudPendienteEn(ausencias, dia);

  /// Turnos agrupados por día de inicio en hora local (claves en orden
  /// cronológico). En hora local: un turno de las 00:00 en Madrid se guarda
  /// a las 23:00 UTC del día anterior
  Map<DateTime, List<TurnoEntity>> get porDia {
    final Map<DateTime, List<TurnoEntity>> dias = <DateTime, List<TurnoEntity>>{};
    for (final TurnoEntity t in turnos) {
      final DateTime inicio = t.inicioReal;
      final DateTime dia = DateTime(inicio.year, inicio.month, inicio.day);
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
      fichajes: fichajes,
      sinFichaje: sinFichaje,
      ausencias: ausencias,
      festivos: festivos,
      error: error,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[status, vista, ancla, turnos, proximo, fichajes, sinFichaje, ausencias, festivos, error];
}
