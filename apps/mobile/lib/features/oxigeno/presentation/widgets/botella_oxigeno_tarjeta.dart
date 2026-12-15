import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/oxigeno_cubit.dart';

final DateFormat _fecha = DateFormat('dd/MM HH:mm');

/// Color del nivel según los umbrales de la empresa: rojo si se pide reposición, ámbar en aviso, verde por encima
Color colorNivelOxigeno(int? nivel, BotellaOxigenoEntity botella) {
  if (nivel == null) {
    return AppColors.onSurfaceMuted;
  }
  if (nivel <= botella.umbralBajoPct) {
    return AppColors.error;
  }
  return nivel <= botella.umbralMedioPct ? AppColors.warning : AppColors.success;
}

/// Botella con su última lectura y el selector del nivel nuevo
class BotellaOxigenoTarjeta extends StatelessWidget {
  const BotellaOxigenoTarjeta({
    super.key,
    required this.botella,
    required this.nivel,
    required this.editado,
    required this.onNivel,
    required this.habilitado,
  });

  final BotellaOxigenoEntity botella;

  /// Nivel mostrado (editado o el último guardado)
  final int? nivel;
  final bool editado;
  final bool habilitado;
  final ValueChanged<double> onNivel;

  @override
  Widget build(BuildContext context) {
    final Color color = colorNivelOxigeno(nivel, botella);
    return AppTarjeta(
      radio: 16,
      colorBorde: editado ? AppColors.primary : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.propane_tank_outlined, color: color, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${botella.productoNombre} · n.º ${botella.posicion}',
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                ),
              ),
              Text(
                nivel == null ? '— %' : '$nivel %',
                style: AppTextStyles.title.copyWith(
                  color: color,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(_ultimaLectura(), style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          Slider(
            value: (nivel ?? 0).toDouble(),
            max: 100,
            divisions: 100 ~/ OxigenoCubit.paso,
            label: '${nivel ?? 0} %',
            activeColor: color,
            onChanged: habilitado ? onNivel : null,
          ),
          if (editado && (nivel ?? 100) <= botella.umbralBajoPct)
            Text(
              'Al guardar se pedirá reposición a farmacia',
              style: AppTextStyles.caption.copyWith(color: AppColors.error, fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }

  String _ultimaLectura() {
    final DateTime? f = botella.registradoAt;
    if (f == null) {
      return 'Sin lecturas registradas';
    }
    final String quien = botella.registradoPorNombre == null ? '' : ' · ${botella.registradoPorNombre}';
    return 'Última: ${botella.nivelPct} % el ${_fecha.format(f)}$quien';
  }
}
