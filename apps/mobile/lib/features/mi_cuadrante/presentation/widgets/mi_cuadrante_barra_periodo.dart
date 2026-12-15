import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_cubit.dart';
import '../cubit/mi_cuadrante_state.dart';

/// Selector Semana/Mes/Año + navegación entre periodos y totales
class MiCuadranteBarraPeriodo extends StatelessWidget {
  const MiCuadranteBarraPeriodo({super.key, required this.state});

  final MiCuadranteState state;

  @override
  Widget build(BuildContext context) {
    final MiCuadranteCubit cubit = context.read<MiCuadranteCubit>();
    final bool listo = state.status == MiCuadranteStatus.listo;
    return Container(
      color: AppColors.surfaceCard,
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<VistaCuadrante>(
                showSelectedIcon: false,
                segments: const <ButtonSegment<VistaCuadrante>>[
                  ButtonSegment<VistaCuadrante>(value: VistaCuadrante.semana, label: Text('Semana')),
                  ButtonSegment<VistaCuadrante>(value: VistaCuadrante.mes, label: Text('Mes')),
                  ButtonSegment<VistaCuadrante>(value: VistaCuadrante.anio, label: Text('Año')),
                ],
                selected: <VistaCuadrante>{state.vista},
                onSelectionChanged: (Set<VistaCuadrante> s) => cubit.cambiarVista(s.first),
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.primary,
                  selectedForegroundColor: Colors.white,
                  foregroundColor: AppColors.gray700,
                  side: const BorderSide(color: AppColors.outline),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              IconButton(
                onPressed: listo ? cubit.anterior : null,
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Anterior',
              ),
              Expanded(child: _Titulo(state: state)),
              IconButton(
                onPressed: listo ? cubit.siguiente : null,
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Siguiente',
              ),
              TextButton(
                onPressed: listo ? cubit.irAHoy : null,
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: const Text('Hoy'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.state});

  final MiCuadranteState state;

  @override
  Widget build(BuildContext context) {
    final int n = state.turnos.length;
    final String totales = state.status != MiCuadranteStatus.listo
        ? 'Cargando…'
        : n == 0
            ? 'Sin turnos'
            : '$n ${n == 1 ? 'turno' : 'turnos'} · ${formatoDuracion(horasDe(state.turnos))}';
    return Column(
      children: <Widget>[
        Text(tituloPeriodo(state.vista, state.ancla), style: AppTextStyles.subtitle, textAlign: TextAlign.center),
        Text(totales, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
      ],
    );
  }
}

/// "14 – 20 dic 2026" / "Diciembre 2026" / "2026"
String tituloPeriodo(VistaCuadrante vista, DateTime ancla) {
  String mesCorto(DateTime d) => DateFormat('MMM', 'es_ES').format(d).replaceAll('.', '');
  switch (vista) {
    case VistaCuadrante.semana:
      final RangoCuadrante r = rangoDe(vista, ancla);
      final DateTime a = r.desde;
      final DateTime b = DateTime(a.year, a.month, a.day + 6);
      if (a.month == b.month) {
        return '${a.day} – ${b.day} ${mesCorto(b)} ${b.year}';
      }
      return '${a.day} ${mesCorto(a)} – ${b.day} ${mesCorto(b)} ${b.year}';
    case VistaCuadrante.mes:
      final String m = DateFormat('MMMM y', 'es_ES').format(ancla);
      return '${m[0].toUpperCase()}${m.substring(1)}';
    case VistaCuadrante.anio:
      return '${ancla.year}';
  }
}
