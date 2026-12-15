import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/services/jornadas_semana.dart';

/// Lista de jornadas de la semana en una tarjeta con separadores
class FichajesSemanaLista extends StatelessWidget {
  const FichajesSemanaLista({super.key, required this.jornadas});

  final List<JornadaFichada> jornadas;

  @override
  Widget build(BuildContext context) {
    if (jornadas.isEmpty) {
      return const _SinFichajes();
    }
    return AppTarjeta(
      radio: 16,
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < jornadas.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.outline),
            _FilaJornada(jornada: jornadas[i]),
          ],
        ],
      ),
    );
  }
}

/// "Hoy · Mar 8 dic" + "07:00 – 15:00" + duración
class _FilaJornada extends StatelessWidget {
  const _FilaJornada({required this.jornada});

  final JornadaFichada jornada;

  @override
  Widget build(BuildContext context) {
    final Color colorDuracion = jornada.enCurso ? AppColors.primary : AppColors.onSurface;
    final TextStyle etiqueta = AppTextStyles.subtitle.copyWith(color: AppColors.onSurface, height: 20 / 16);
    const List<FontFeature> numeros = <FontFeature>[FontFeature.tabularFigures()];

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(_dia(jornada.inicio), style: etiqueta),
                const SizedBox(height: 2),
                Text(
                  _horario(jornada),
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.onSurfaceMuted,
                    fontFeatures: numeros,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatHorasMinutos(jornada.duracion),
            style: etiqueta.copyWith(color: colorDuracion, fontFeatures: numeros),
          ),
        ],
      ),
    );
  }

  /// "Hoy · Mar 8 dic", "Ayer · Lun 7 dic" o "Domingo 6 dic"
  static String _dia(DateTime inicio) {
    final DateTime hoy = DateUtils.dateOnly(DateTime.now());
    final DateTime dia = DateUtils.dateOnly(inicio);
    final String corto = DateFormat('EEE d MMM', 'es').format(inicio).replaceAll('.', '');
    if (dia == hoy) {
      return 'Hoy · ${_capitalizar(corto)}';
    }
    if (dia == hoy.subtract(const Duration(days: 1))) {
      return 'Ayer · ${_capitalizar(corto)}';
    }
    return _capitalizar(DateFormat('EEEE d MMM', 'es').format(inicio).replaceAll('.', ''));
  }

  /// "07:00 – 15:00", "22:00 – 06:00 (+1)" o "Entrada 07:02 · En curso"
  static String _horario(JornadaFichada j) {
    final DateFormat hora = DateFormat('HH:mm');
    final DateTime? fin = j.fin;
    if (fin == null) {
      return 'Entrada ${hora.format(j.inicio)} · En curso';
    }
    final int dias = DateUtils.dateOnly(fin).difference(DateUtils.dateOnly(j.inicio)).inDays;
    return '${hora.format(j.inicio)} – ${hora.format(fin)}${dias > 0 ? ' (+$dias)' : ''}';
  }

  static String _capitalizar(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Estado vacío compacto dentro de la página con scroll
class _SinFichajes extends StatelessWidget {
  const _SinFichajes();

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      radio: 16,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: <Widget>[
          const Icon(Icons.history_rounded, size: 32, color: AppColors.gray400),
          const SizedBox(height: 8),
          Text(
            'Sin fichajes esta semana',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600, color: AppColors.onSurface),
          ),
          const SizedBox(height: 2),
          Text(
            'Tus jornadas aparecerán aquí',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}
