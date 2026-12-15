import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_state.dart';
import 'mi_cuadrante_calendario.dart';
import 'mi_cuadrante_leyenda.dart';

/// Vista anual: 12 meses en miniatura; al tocar uno se abre su vista mensual
class MiCuadranteVistaAnio extends StatelessWidget {
  const MiCuadranteVistaAnio({
    super.key,
    required this.state,
    required this.onRefrescar,
    required this.onAbrirMes,
  });

  final MiCuadranteState state;
  final Future<void> Function() onRefrescar;
  final ValueChanged<DateTime> onAbrirMes;

  @override
  Widget build(BuildContext context) {
    final DateTime hoy = soloDia(DateTime.now());
    final Map<DateTime, List<TurnoEntity>> porDia = state.porDia;
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final int columnas = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 560 ? 3 : 2);
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                sliver: SliverToBoxAdapter(child: MiCuadranteLeyenda()),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                sliver: SliverGrid.builder(
                  itemCount: 12,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columnas,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 196,
                  ),
                  itemBuilder: (BuildContext context, int i) {
                    final DateTime mes = DateTime(state.ancla.year, i + 1);
                    return _MiniMes(
                      mes: mes,
                      porDia: porDia,
                      hoy: hoy,
                      motivoDe: state.motivoDe,
                      esDiaDeGuardia: state.esDiaDeGuardia,
                      onTap: () => onAbrirMes(mes),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MiniMes extends StatelessWidget {
  const _MiniMes({
    required this.mes,
    required this.porDia,
    required this.hoy,
    required this.onTap,
    required this.motivoDe,
    required this.esDiaDeGuardia,
  });

  final DateTime mes;
  final Map<DateTime, List<TurnoEntity>> porDia;
  final DateTime hoy;
  final VoidCallback onTap;
  final String? Function(DateTime dia) motivoDe;
  final bool Function(DateTime dia) esDiaDeGuardia;

  @override
  Widget build(BuildContext context) {
    final RangoCuadrante rango = rangoDe(VistaCuadrante.mes, mes);
    final List<TurnoEntity> turnos = porDia.entries
        .where((MapEntry<DateTime, List<TurnoEntity>> e) => rango.contiene(e.key))
        .expand((MapEntry<DateTime, List<TurnoEntity>> e) => e.value)
        .toList();
    final bool actual = rango.contiene(hoy);
    final String nombre = DateFormat('MMMM', 'es_ES').format(mes);
    return AppTarjeta(
      onTap: onTap,
      destacada: actual,
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${nombre[0].toUpperCase()}${nombre.substring(1)}',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: actual ? AppColors.primary : AppColors.onSurface,
                    ),
                  ),
                ),
                Text(
                  turnos.isEmpty ? '—' : formatoDuracion(horasDe(turnos)),
                  style: AppTextStyles.caption.copyWith(fontSize: 11, color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          MiCuadranteCalendario(mes: mes, porDia: porDia, hoy: hoy, motivoDe: motivoDe,
            esDiaDeGuardia: esDiaDeGuardia,
            mini: true,
          ),
        ],
      ),
    );
  }
}
