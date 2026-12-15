import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:material_ui/material_ui.dart';

/// Estado de la jornada con punto de color
class JornadaEstadoDot extends StatelessWidget {
  const JornadaEstadoDot({required this.estado, super.key});

  final EstadoJornada estado;

  @override
  Widget build(BuildContext context) =>
      GestionDotLabel(label: estado.etiqueta, color: JornadaFormato.colorEstado(estado));
}

/// Badge ajustado al texto
class JornadaBadge extends StatelessWidget {
  const JornadaBadge({required this.texto, required this.color, this.icono, this.tachado = false, super.key});

  final String texto;
  final Color color;
  final IconData? icono;
  final bool tachado;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icono != null) ...<Widget>[Icon(icono, size: 13, color: color), const SizedBox(width: 4)],
              Text(
                texto,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: color,
                  decoration: tachado ? TextDecoration.lineThrough : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Incidencias de una jornada en una celda (la primera + contador)
class JornadaIncidenciasCell extends StatelessWidget {
  const JornadaIncidenciasCell({required this.jornada, super.key});

  final JornadaDia jornada;

  @override
  Widget build(BuildContext context) {
    final List<IncidenciaJornada> todas = jornada.incidencias;
    if (todas.isEmpty) {
      return const SizedBox.shrink();
    }
    final List<IncidenciaJornada> pendientes = jornada.pendientes;
    final IncidenciaJornada i = pendientes.isNotEmpty ? pendientes.first : todas.first;
    final int resto = todas.length - 1;
    return Tooltip(
      message: todas.map((IncidenciaJornada x) => '${x.texto}${x.resuelta ? ' ✓' : ''}').join('\n'),
      child: JornadaBadge(
        texto: resto > 0 ? '${i.tipo.etiqueta} +$resto' : i.tipo.etiqueta,
        color: JornadaFormato.colorIncidencia(i),
        icono: i.resuelta ? Icons.check : Icons.warning_amber_rounded,
        tachado: i.resuelta && i.tipo != TipoIncidenciaJornada.manual,
      ),
    );
  }
}
