import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno.dart';
import 'package:ambutrack_web/features/turnos/presentation/widgets/turno_form/turno_form_utils.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta seleccionable con un turno sugerido (habitual o último)
class TurnoSugerenciaCard extends StatelessWidget {
  const TurnoSugerenciaCard({
    required this.sugerencia,
    required this.habitual,
    required this.detalle,
    required this.total,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final SugerenciaTurno sugerencia;

  /// true = habitual (★), false = último turno (↺)
  final bool habitual;

  /// "Base Centro · 1234-ABC · TES"
  final String detalle;

  /// Turnos analizados (para "14 de 20")
  final int total;
  final bool selected;
  final VoidCallback onTap;

  static final DateFormat _fmt = DateFormat('dd/MM');

  @override
  Widget build(BuildContext context) {
    final Color color = TurnoFormUtils.tipoColor(sugerencia.tipoTurno);
    final String cabecera = habitual
        ? 'HABITUAL · ${sugerencia.veces} de $total'
        : 'ÚLTIMO TURNO · ${_fmt.format(sugerencia.fechaUltima)}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.06) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? AppColors.primary : AppColors.gray300, width: selected ? 1.5 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(habitual ? Icons.star_rounded : Icons.history, size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    cabecera,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                if (selected) const Icon(Icons.check_circle, size: 16, color: AppColors.primary),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${sugerencia.tipoTurno.nombre}  ${sugerencia.horaInicio} – ${sugerencia.horaFin}',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
            ),
            if (detalle.isNotEmpty)
              Text(detalle, style: GestionFormStyle.hint.copyWith(color: AppColors.gray600, fontSize: 12)),
            if (sugerencia.vehiculoOcupado) const _AvisoVehiculoOcupado(),
          ],
        ),
      ),
    );
  }
}

class _AvisoVehiculoOcupado extends StatelessWidget {
  const _AvisoVehiculoOcupado();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 2),
      child: Row(
        children: <Widget>[
          Icon(Icons.warning_amber_rounded, size: 13, color: AppColors.warning),
          SizedBox(width: 4),
          Flexible(
            child: Text(
              'Vehículo ocupado ese día: se asignará sin vehículo',
              style: TextStyle(fontSize: 11.5, color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un dato del resumen de asignación (icono, etiqueta y valor)
class TurnoResumenDato {
  const TurnoResumenDato(this.icon, this.label, this.value, {this.required = false});

  final IconData icon;
  final String label;
  final String? value;
  final bool required;
}

/// Resumen compacto de la asignación con botón para desplegar los selectores
class TurnoResumenCard extends StatelessWidget {
  const TurnoResumenCard({
    required this.datos,
    required this.expanded,
    required this.onToggle,
    super.key,
  });

  final List<TurnoResumenDato> datos;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Wrap(
              spacing: 16,
              runSpacing: 6,
              children: datos.map((TurnoResumenDato d) => _ResumenItem(dato: d)).toList(),
            ),
          ),
          TextButton.icon(
            onPressed: onToggle,
            icon: Icon(expanded ? Icons.expand_less : Icons.expand_more, size: 18),
            label: Text(expanded ? 'Ocultar' : 'Cambiar'),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _ResumenItem extends StatelessWidget {
  const _ResumenItem({required this.dato});

  final TurnoResumenDato dato;

  @override
  Widget build(BuildContext context) {
    final bool falta = dato.value == null;
    final Color color = falta ? (dato.required ? AppColors.error : AppColors.gray400) : AppColors.gray800;
    return Tooltip(
      message: dato.label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(dato.icon, size: 15, color: falta ? color : AppColors.gray500),
          const SizedBox(width: 4),
          Text(
            dato.value ?? 'Sin ${dato.label.toLowerCase()}',
            style: TextStyle(fontSize: 12.5, color: color, fontWeight: falta ? FontWeight.w400 : FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// "8 h · termina el día siguiente" bajo las horas
class TurnoDuracionInfo extends StatelessWidget {
  const TurnoDuracionInfo({required this.horaInicio, required this.horaFin, super.key});

  final String horaInicio;
  final String horaFin;

  @override
  Widget build(BuildContext context) {
    if (TurnoFormUtils.validarHora(horaInicio) != null || TurnoFormUtils.validarHora(horaFin) != null) {
      return const SizedBox.shrink();
    }
    final TurnoFechas f = TurnoFechas.de(DateTime(2000), horaInicio, horaFin);
    final int minutos = f.fin.difference(f.inicio).inMinutes;
    final String duracion = minutos % 60 == 0 ? '${minutos ~/ 60} h' : '${minutos ~/ 60} h ${minutos % 60} min';
    final bool cruza = TurnoFechas.cruzaMedianoche(horaInicio, horaFin);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Icon(cruza ? Icons.nightlight_round : Icons.timelapse, size: 14, color: AppColors.gray500),
          const SizedBox(width: 6),
          Text(
            cruza ? '$duracion · termina el día siguiente' : duracion,
            style: const TextStyle(fontSize: 12, color: AppColors.gray600),
          ),
        ],
      ),
    );
  }
}
