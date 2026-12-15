import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/context_menu/custom_context_menu.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/widgets/common/traslado_gestion_helpers.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final DateFormat _hhmm = DateFormat('HH:mm');

String horaPlanificacion(DateTime? d) => d == null ? '' : _hhmm.format(d.toLocal());

/// Celda que ocupa todo su hueco y abre el menú contextual con clic derecho
class PlanificarMenuCell extends StatelessWidget {
  const PlanificarMenuCell({
    required this.options,
    required this.child,
    this.alignment = Alignment.centerLeft,
    super.key,
  });

  final List<ContextMenuOption> options;
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return CustomContextMenu(
      menuOptions: options,
      child: SizedBox.expand(
        child: Align(alignment: alignment, child: child),
      ),
    );
  }
}

/// Flecha de ida (verde) o vuelta (roja) y eslabón si tiene pareja ese día
class PlanificarTipoCell extends StatelessWidget {
  const PlanificarTipoCell({required this.ida, required this.tipo, this.pareja, super.key});

  final bool ida;
  final String tipo;
  final TrasladoEntity? pareja;

  String get _tooltip {
    final TrasladoEntity? p = pareja;
    final String base = tipo.isEmpty ? 'Sin tipo' : tipo;
    if (p == null) {
      return base;
    }
    final String quien = p.idConductor == null ? 'sin conductor' : 'asignada';
    return '$base · ${ida ? 'Vuelta' : 'Ida'} a las ${horaPlanificacion(p.horaProgramada)} ($quien)';
  }

  @override
  Widget build(BuildContext context) {
    final Color color = ida ? AppColors.success : AppColors.error;
    return Tooltip(
      message: _tooltip,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 26,
              height: 20,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Icon(ida ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded, size: 15, color: color),
            ),
            if (pareja != null) ...<Widget>[
              const SizedBox(width: 3),
              const Icon(Icons.link, size: 14, color: AppColors.gray500),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hora programada: azul; naranja si faltan < 2 h sin conductor; rojo si < 1 h o ya ha pasado
/// (el motivo sale al pasar el ratón)
class PlanificarHoraCell extends StatelessWidget {
  const PlanificarHoraCell({required this.hora, required this.urgencia, super.key});

  final String hora;
  final UrgenciaTraslado urgencia;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (urgencia) {
      UrgenciaTraslado.critica => AppColors.error,
      UrgenciaTraslado.proxima => AppColors.warning,
      UrgenciaTraslado.ninguna => AppColors.primary,
    };
    final Widget text = Text(
      hora,
      style: TextStyle(fontWeight: FontWeight.w700, color: color),
    );
    if (urgencia == UrgenciaTraslado.ninguna) {
      return text;
    }
    return Tooltip(
      message: urgencia == UrgenciaTraslado.critica
          ? 'Sin conductor: falta menos de 1 hora o la hora ya ha pasado'
          : 'Sin conductor y faltan menos de 2 horas',
      child: text,
    );
  }
}

/// Conductor con aviso (⚠) si hay conflictos
class PlanificarConductorCell extends StatelessWidget {
  const PlanificarConductorCell({required this.nombre, required this.avisos, super.key});

  final String nombre;
  final List<String> avisos;

  @override
  Widget build(BuildContext context) {
    final Widget text = TrasladoCellText(nombre.isEmpty ? '—' : nombre, bold: true);
    if (avisos.isEmpty) {
      return text;
    }
    return Tooltip(
      message: avisos.join('\n'),
      child: Row(
        children: <Widget>[
          const Icon(Icons.warning_amber_rounded, size: 15, color: AppColors.warning),
          const SizedBox(width: 4),
          Flexible(child: text),
        ],
      ),
    );
  }
}

/// Necesidades del paciente en una sola columna (silla, camilla, ayuda, acompañante)
class PlanificarNecesidadesCell extends StatelessWidget {
  const PlanificarNecesidadesCell({required this.traslado, super.key});

  final TrasladoEntity traslado;

  static String texto(TrasladoEntity t) => <String>[
    if (t.requiereSillaRuedas ?? false) 'Silla de ruedas',
    if (t.requiereCamilla ?? false) 'Camilla',
    if (t.requiereAyuda ?? false) 'Ayuda',
    if (t.requiereAcompanante ?? false) 'Acompañante',
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final List<IconData> iconos = <IconData>[
      if (t.requiereSillaRuedas ?? false) Icons.accessible,
      if (t.requiereCamilla ?? false) Icons.airline_seat_flat,
      if (t.requiereAyuda ?? false) Icons.back_hand_outlined,
      if (t.requiereAcompanante ?? false) Icons.people_outline,
    ];
    if (iconos.isEmpty) {
      return const SizedBox.shrink();
    }
    return Tooltip(
      message: texto(t),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final IconData i in iconos)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(i, size: 16, color: AppColors.secondary),
              ),
          ],
        ),
      ),
    );
  }
}
