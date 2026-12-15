import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:material_ui/material_ui.dart';

/// Ficha de una persona en el resumen: calendario del mes y totales
class ResumenDetailPanel extends StatelessWidget {
  const ResumenDetailPanel({
    required this.resumen,
    required this.jornadas,
    required this.mes,
    required this.onRegistroPdf,
    required this.onDia,
    super.key,
  });

  final ResumenPersona? resumen;
  final List<JornadaDia> jornadas;
  final DateTime mes;
  final VoidCallback onRegistroPdf;
  final ValueChanged<JornadaDia> onDia;

  @override
  Widget build(BuildContext context) {
    final ResumenPersona? r = resumen;
    if (r == null) {
      return const GestionDetailEmpty(message: 'Selecciona una persona para ver su mes y su registro de jornada');
    }
    return GestionDetailPanel(
      title: r.personal.nombreCompleto.toUpperCase(),
      badges: <Widget>[GestionDotLabel(label: JornadaFormato.mes(mes), color: AppColors.primary)],
      tabs: <GestionDetailTab>[
        GestionDetailTab(
          label: 'Mes',
          child: GestionDetailBody(
            children: <Widget>[
              const GestionDetailSection(title: 'Calendario'),
              ResumenCalendario(mes: mes, jornadas: jornadas, onDia: onDia),
              const SizedBox(height: 6),
              const ResumenLeyenda(),
              const GestionDetailSection(title: 'Totales'),
              GestionDetailField(label: 'Trabajado', value: JornadaFormato.duracion(r.trabajado)),
              GestionDetailField(label: 'Planificado', value: JornadaFormato.duracion(r.planificado)),
              GestionDetailField(label: 'Extra', value: JornadaFormato.duracion(r.extra)),
              GestionDetailField(label: 'Déficit', value: JornadaFormato.duracion(r.deficit)),
              GestionDetailField(label: 'Puntualidad', value: '${r.puntualidad}% (${r.retrasos} retrasos)'),
              GestionDetailField(
                label: 'Ausencias',
                value: '${r.diasAusencia} días · ${r.diasVacaciones} vacaciones',
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRegistroPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('Registro de jornada (PDF)'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Calendario mensual coloreado por estado de la jornada
class ResumenCalendario extends StatelessWidget {
  const ResumenCalendario({required this.mes, required this.jornadas, required this.onDia, super.key});

  final DateTime mes;
  final List<JornadaDia> jornadas;
  final ValueChanged<JornadaDia> onDia;

  @override
  Widget build(BuildContext context) {
    final DateTime primero = DateTime(mes.year, mes.month);
    final int dias = DateTime(mes.year, mes.month + 1, 0).day;
    final Map<int, JornadaDia> porDia = <int, JornadaDia>{for (final JornadaDia j in jornadas) j.fecha.day: j};
    final List<int?> celdas = <int?>[for (int i = 1; i < primero.weekday; i++) null, for (int d = 1; d <= dias; d++) d];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 3,
      crossAxisSpacing: 3,
      childAspectRatio: 1.1,
      children: <Widget>[
        for (final String d in JornadaFormato.diasCortos)
          Center(
            child: Text(d.substring(0, 1), style: const TextStyle(fontSize: 11, color: AppColors.gray500)),
          ),
        for (final int? d in celdas)
          if (d == null) const SizedBox.shrink() else _CeldaDia(dia: d, jornada: porDia[d], onDia: onDia),
      ],
    );
  }
}

class _CeldaDia extends StatelessWidget {
  const _CeldaDia({required this.dia, required this.jornada, required this.onDia});

  final int dia;
  final JornadaDia? jornada;
  final ValueChanged<JornadaDia> onDia;

  @override
  Widget build(BuildContext context) {
    final JornadaDia? j = jornada;
    final Color color = j == null
        ? AppColors.gray100
        : (j.pendientes.any((IncidenciaJornada i) => !i.tipo.grave) && j.estado == EstadoJornada.completa
              ? AppColors.warning
              : JornadaFormato.colorEstado(j.estado));
    return Tooltip(
      message: j == null
          ? 'Libre'
          : '${j.estado.etiqueta} · ${JornadaFormato.duracion(j.trabajado)}'
                '${j.pendientes.isEmpty ? '' : '\n${j.pendientes.map((IncidenciaJornada i) => i.texto).join('\n')}'}',
      child: Material(
        color: color.withValues(alpha: j == null ? 1 : 0.18),
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: j == null ? null : () => onDia(j),
          child: Center(
            child: Text(
              '$dia',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: j == null ? AppColors.gray400 : color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Leyenda de colores del calendario
class ResumenLeyenda extends StatelessWidget {
  const ResumenLeyenda({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      children: <Widget>[
        for (final (String, Color) e in <(String, Color)>[
          ('Completa', AppColors.success),
          ('Con desvío', AppColors.warning),
          ('Sin fichaje', AppColors.error),
          ('Ausencia', AppColors.turnoMorado),
          ('En curso', AppColors.primary),
        ])
          GestionDotLabel(label: e.$1, color: e.$2, fontSize: 11),
      ],
    );
  }
}
