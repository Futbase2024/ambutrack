import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Parte de un turno: el inicio de turno (km, combustible, cierre) más los
/// servicios finalizados ese día por el trabajador.
class ParteTurno extends Equatable {
  const ParteTurno({required this.inicio, required this.fecha, required this.serviciosRealizados});

  final InicioTurnoEntity inicio;

  /// Día del parte (fecha local del inicio de turno, sin hora)
  final DateTime fecha;

  final int serviciosRealizados;

  /// Enviado = el turno se cerró con km final
  bool get enviado => inicio.finTurnoAt != null;

  bool get rechazado => inicio.estadoValidacion == EstadoValidacionInicio.rechazado;

  /// Observaciones: puntos del checklist no correctos y P-10 entregados
  List<String> get observaciones => <String>[
        for (final ChecklistInicioItem i in inicio.checklistItems)
          if (!i.correcto) '${i.nombre}${(i.observacion?.trim().isNotEmpty ?? false) ? ': ${i.observacion}' : ''}',
        if (inicio.numerosP10?.trim().isNotEmpty ?? false) 'P-10 entregados: ${inicio.numerosP10}',
      ];

  /// Construye los partes a partir de los inicios y los traslados del rango.
  ///
  /// Devuelve los partes del más reciente al más antiguo. Los inicios sin
  /// fecha de creación se descartan.
  static List<ParteTurno> construir({
    required List<InicioTurnoEntity> inicios,
    required List<TrasladoEntity> traslados,
  }) {
    final Map<DateTime, int> finalizadosPorDia = <DateTime, int>{};
    for (final TrasladoEntity t in traslados) {
      final DateTime? f = t.fecha?.toLocal();
      if (f != null && EstadoTraslado.fromValue(t.estado) == EstadoTraslado.finalizado) {
        final DateTime dia = soloFecha(f);
        finalizadosPorDia[dia] = (finalizadosPorDia[dia] ?? 0) + 1;
      }
    }

    final List<ParteTurno> partes = <ParteTurno>[
      for (final InicioTurnoEntity i in inicios)
        if (i.createdAt != null)
          ParteTurno(
            inicio: i,
            fecha: soloFecha(i.createdAt!.toLocal()),
            serviciosRealizados: finalizadosPorDia[soloFecha(i.createdAt!.toLocal())] ?? 0,
          ),
    ]..sort((ParteTurno a, ParteTurno b) => b.inicio.createdAt!.compareTo(a.inicio.createdAt!));
    return partes;
  }

  static DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  List<Object?> get props => <Object?>[inicio, fecha, serviciosRealizados];
}
