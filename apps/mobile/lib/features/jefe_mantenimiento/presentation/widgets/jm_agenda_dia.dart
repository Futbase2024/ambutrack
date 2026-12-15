import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jm_calendario_mes.dart';

/// Citas del día seleccionado
class JmAgendaDia extends StatelessWidget {
  const JmAgendaDia({super.key, required this.dia, required this.citas});

  final DateTime dia;
  final List<CitaMantenimientoEntity> citas;

  @override
  Widget build(BuildContext context) {
    final String titulo = DateFormat("EEEE, d 'de' MMMM", 'es').format(dia);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          '${titulo[0].toUpperCase()}${titulo.substring(1)}',
          style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: 8),
        if (citas.isEmpty)
          const AppTarjeta(child: JefaturaVacio('No hay mantenimientos ni ITV programados este día.'))
        else
          for (final CitaMantenimientoEntity c in citas)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: JmCitaCard(cita: c),
            ),
      ],
    );
  }
}

/// Tarjeta de una cita: qué, vehículo, hora, lugar y si tráfico está avisado
class JmCitaCard extends StatelessWidget {
  const JmCitaCard({super.key, required this.cita});

  final CitaMantenimientoEntity cita;

  static final DateFormat _hora = DateFormat('HH:mm');

  String get _titulo {
    final String base =
        cita.descripcion ?? (cita.tipo == TipoCitaMantenimiento.itv ? 'ITV periódica' : cita.tipo.nombre);
    final String? indicativo = cita.numeroInterno;
    return (indicativo == null || indicativo.isEmpty) ? base : '$base · $indicativo';
  }

  String get _detalle {
    final List<String> partes = <String>[
      cita.matricula,
      if (cita.inicio != null) _hora.format(cita.inicio!),
      ?cita.lugar,
    ];
    return partes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final Color color = colorTipoCita(cita.tipo);
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(_titulo, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
                    const SizedBox(height: 2),
                    Text(_detalle, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _Etiqueta(texto: cita.tipo.nombre, color: color),
            ],
          ),
          if (cita.traficoAvisado) ...<Widget>[const SizedBox(height: 10), _AvisoTrafico(cita: cita)],
        ],
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(999)),
      child: Text(texto, style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
    );
  }
}

class _AvisoTrafico extends StatelessWidget {
  const _AvisoTrafico({required this.cita});

  final CitaMantenimientoEntity cita;

  @override
  Widget build(BuildContext context) {
    final DateFormat h = DateFormat('HH:mm');
    final String franja = (cita.inicio != null && cita.fin != null)
        ? ' · No disponible ${h.format(cita.inicio!)}–${h.format(cita.fin!)}'
        : '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: <Widget>[
          const Icon(Icons.notifications_active_outlined, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Jefe de tráfico avisado$franja',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
