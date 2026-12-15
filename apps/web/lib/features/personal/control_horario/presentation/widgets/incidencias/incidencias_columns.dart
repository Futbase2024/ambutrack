import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_chips.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/jornadas/jornadas_columns.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/common/personal_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Fila de la bandeja de incidencias
class IncidenciaFila {
  const IncidenciaFila({required this.jornada, required this.incidencia});

  final JornadaDia jornada;
  final IncidenciaJornada incidencia;

  String get id => '${jornada.id}|${incidencia.tipo.valor}';
}

/// Incidencias de las jornadas (sin las informativas de fichaje manual)
List<IncidenciaFila> incidenciasDe(List<JornadaDia> jornadas, {required bool incluirResueltas}) {
  return <IncidenciaFila>[
    for (final JornadaDia j in jornadas)
      for (final IncidenciaJornada i in j.incidencias)
        if (i.tipo != TipoIncidenciaJornada.manual && (incluirResueltas || !i.resuelta))
          IncidenciaFila(jornada: j, incidencia: i),
  ];
}

final List<GestionColumn<IncidenciaFila>> incidenciasColumns = <GestionColumn<IncidenciaFila>>[
  GestionColumn<IncidenciaFila>(
    label: 'Persona',
    flex: 3,
    filterValue: (IncidenciaFila f) => gestionFiltroTexto(f.jornada.personal.nombreCompleto.toUpperCase()),
    sortValue: (IncidenciaFila f) => f.jornada.personal.nombreCompleto.toUpperCase(),
    cell: (IncidenciaFila f) => JornadaCellText(f.jornada.personal.nombreCompleto.toUpperCase(), bold: true),
  ),
  GestionColumn<IncidenciaFila>(
    label: 'Fecha',
    width: 100,
    sortValue: (IncidenciaFila f) => f.jornada.fecha,
    cell: (IncidenciaFila f) => JornadaCellText(JornadaFormato.fechaCorta(f.jornada.fecha)),
  ),
  GestionColumn<IncidenciaFila>(
    label: 'Incidencia',
    width: 170,
    filterValue: (IncidenciaFila f) => f.incidencia.tipo.etiqueta,
    filterKind: GestionFilterKind.lista,
    sortValue: (IncidenciaFila f) => f.incidencia.tipo.index,
    cell: (IncidenciaFila f) => JornadaBadge(
      texto: f.incidencia.tipo.etiqueta,
      color: JornadaFormato.colorIncidencia(f.incidencia),
      icono: f.incidencia.tipo.grave ? Icons.error_outline : Icons.schedule,
    ),
  ),
  GestionColumn<IncidenciaFila>(
    label: 'Detalle',
    flex: 2,
    cell: (IncidenciaFila f) => JornadaCellText(f.incidencia.detalle ?? JornadaFormato.vacio),
  ),
  GestionColumn<IncidenciaFila>(
    label: 'Turno',
    width: 110,
    cell: (IncidenciaFila f) => JornadaCellText(JornadaFormato.turno(f.jornada)),
  ),
  GestionColumn<IncidenciaFila>(
    label: 'Estado',
    width: 140,
    filterValue: (IncidenciaFila f) => f.incidencia.resuelta ? 'Resuelta' : 'Pendiente',
    filterKind: GestionFilterKind.lista,
    sortValue: (IncidenciaFila f) => f.incidencia.resuelta ? 1 : 0,
    cell: (IncidenciaFila f) => JornadaBadge(
      texto: f.incidencia.resolucion?.accion.etiqueta ?? 'Pendiente',
      color: JornadaFormato.colorIncidencia(f.incidencia),
    ),
  ),
];
