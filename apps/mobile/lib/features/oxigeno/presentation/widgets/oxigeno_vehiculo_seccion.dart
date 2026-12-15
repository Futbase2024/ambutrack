import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/oxigeno_repository.dart';
import 'botella_oxigeno_tarjeta.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy HH:mm');

/// Niveles de oxígeno del vehículo (solo lectura) para la ficha de farmacia
class OxigenoVehiculoSeccion extends StatefulWidget {
  const OxigenoVehiculoSeccion({super.key, required this.vehiculoId});

  final String vehiculoId;

  @override
  State<OxigenoVehiculoSeccion> createState() => _OxigenoVehiculoSeccionState();
}

class _OxigenoVehiculoSeccionState extends State<OxigenoVehiculoSeccion> {
  late Future<List<BotellaOxigenoEntity>> _botellas = _cargar();

  Future<List<BotellaOxigenoEntity>> _cargar() async {
    try {
      return await getIt<OxigenoRepository>().getBotellas(widget.vehiculoId);
    } catch (e) {
      debugPrint('❌ OxigenoVehiculoSeccion: $e');
      rethrow;
    }
  }

  @override
  void didUpdateWidget(OxigenoVehiculoSeccion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vehiculoId != widget.vehiculoId) {
      _botellas = _cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<BotellaOxigenoEntity>>(
      future: _botellas,
      builder: (BuildContext context, AsyncSnapshot<List<BotellaOxigenoEntity>> snap) {
        final List<BotellaOxigenoEntity> botellas = snap.data ?? <BotellaOxigenoEntity>[];
        final int bajas = botellas.where((BotellaOxigenoEntity b) => !b.sinLectura && b.bajo).length;
        return JefaturaSeccion(
          titulo: 'Oxígeno',
          icono: Icons.propane_tank_outlined,
          color: bajas > 0 ? AppColors.error : AppColors.primary,
          accion: bajas > 0
              ? IntrinsicWidth(child: AppBadgeEstado(estilo: AppBadgeEstilo.error('$bajas bajas')))
              : null,
          child: switch ((snap.connectionState == ConnectionState.done, snap.hasError, botellas.isEmpty)) {
            (false, _, _) => const Center(child: CircularProgressIndicator()),
            (_, true, _) => const JefaturaVacio('No se pudieron cargar los niveles'),
            (_, _, true) => const JefaturaVacio('Sin botellas de oxígeno en la dotación'),
            _ => Column(
              children: <Widget>[for (final BotellaOxigenoEntity b in botellas) _FilaBotella(botella: b)],
            ),
          },
        );
      },
    );
  }
}

class _FilaBotella extends StatelessWidget {
  const _FilaBotella({required this.botella});

  final BotellaOxigenoEntity botella;

  @override
  Widget build(BuildContext context) {
    final BotellaOxigenoEntity b = botella;
    final Color color = colorNivelOxigeno(b.nivelPct, b);
    final DateTime? fecha = b.registradoAt;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${b.productoNombre} · nº ${b.posicion}',
                  style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                b.sinLectura ? '—' : '${b.nivelPct} %',
                style: AppTextStyles.body.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: (b.nivelPct ?? 0) / 100,
            color: color,
            backgroundColor: AppColors.outline,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 2),
          Text(
            fecha == null
                ? 'Sin lecturas registradas'
                : '${_fecha.format(fecha.toLocal())}${b.registradoPorNombre == null ? '' : ' · ${b.registradoPorNombre}'}',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}
