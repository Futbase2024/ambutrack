import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_chips.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/common/personal_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Texto de celda (gris claro si está vacío)
class JornadaCellText extends StatelessWidget {
  const JornadaCellText(this.value, {this.bold = false, this.color, super.key});

  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        color: value == JornadaFormato.vacio ? AppColors.gray300 : color,
      ),
    );
  }
}

String _nombre(JornadaDia j) => j.personal.nombreCompleto.toUpperCase();

/// Columnas de la rejilla de jornadas
final List<GestionColumn<JornadaDia>> jornadasColumns = <GestionColumn<JornadaDia>>[
  GestionColumn<JornadaDia>(
    label: 'Persona',
    flex: 3,
    filterValue: (JornadaDia j) => gestionFiltroTexto(_nombre(j)),
    sortValue: _nombre,
    cell: (JornadaDia j) => JornadaCellText(_nombre(j), bold: true),
  ),
  GestionColumn<JornadaDia>(
    label: 'Fecha',
    width: 100,
    filterValue: (JornadaDia j) => JornadaFormato.fechaCorta(j.fecha),
    sortValue: (JornadaDia j) => j.fecha,
    cell: (JornadaDia j) => JornadaCellText(JornadaFormato.fechaCorta(j.fecha)),
  ),
  GestionColumn<JornadaDia>(
    label: 'Turno',
    width: 110,
    filterValue: JornadaFormato.turno,
    filterKind: GestionFilterKind.lista,
    sortValue: (JornadaDia j) => j.inicioPlan ?? DateTime(0),
    cell: (JornadaDia j) => JornadaCellText(JornadaFormato.turno(j)),
  ),
  GestionColumn<JornadaDia>(
    label: 'Entrada',
    width: 80,
    sortValue: (JornadaDia j) => j.entrada ?? DateTime(0),
    cell: (JornadaDia j) => JornadaCellText(JornadaFormato.hora(j.entrada)),
  ),
  GestionColumn<JornadaDia>(
    label: 'Salida',
    width: 80,
    sortValue: (JornadaDia j) => j.salida ?? DateTime(0),
    cell: (JornadaDia j) => JornadaCellText(JornadaFormato.hora(j.salida)),
  ),
  GestionColumn<JornadaDia>(
    label: 'Trabajado',
    width: 95,
    alignment: Alignment.centerRight,
    sortValue: (JornadaDia j) => j.trabajado.inMinutes,
    exportValue: (JornadaDia j) => JornadaFormato.duracion(j.trabajado),
    cell: (JornadaDia j) => JornadaCellText(JornadaFormato.duracion(j.trabajado), bold: true),
  ),
  GestionColumn<JornadaDia>(
    label: 'Plan.',
    width: 80,
    alignment: Alignment.centerRight,
    sortValue: (JornadaDia j) => j.planificado.inMinutes,
    cell: (JornadaDia j) => JornadaCellText(JornadaFormato.duracion(j.planificado)),
  ),
  GestionColumn<JornadaDia>(
    label: 'Dif.',
    width: 85,
    alignment: Alignment.centerRight,
    sortValue: (JornadaDia j) => j.diferencia.inMinutes,
    cell: (JornadaDia j) =>
        JornadaCellText(JornadaFormato.diferencia(j.diferencia), color: JornadaFormato.colorDiferencia(j.diferencia)),
  ),
  GestionColumn<JornadaDia>(
    label: 'Estado',
    width: 120,
    filterValue: (JornadaDia j) => j.estado.etiqueta,
    filterKind: GestionFilterKind.lista,
    sortValue: (JornadaDia j) => j.estado.index,
    cell: (JornadaDia j) => JornadaEstadoDot(estado: j.estado),
  ),
  GestionColumn<JornadaDia>(
    label: 'Incidencias',
    flex: 2,
    filterValue: (JornadaDia j) => j.incidencias.isEmpty ? 'Sin incidencias' : j.incidencias.first.tipo.etiqueta,
    filterKind: GestionFilterKind.lista,
    sortValue: (JornadaDia j) => j.pendientes.length,
    exportValue: (JornadaDia j) => j.incidencias.map((IncidenciaJornada i) => i.texto).join(', '),
    cell: (JornadaDia j) => JornadaIncidenciasCell(jornada: j),
  ),
];
