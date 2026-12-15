import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_vehiculo_tile.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/jt_flota_cubit.dart';
import '../widgets/jt_flota_mapa.dart';
import '../widgets/jt_vehiculo_sheet.dart';

/// Flota: vehículos con su última posición y servicio en curso (lista o mapa)
class JtFlotaPage extends StatelessWidget {
  const JtFlotaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JtFlotaCubit>(create: (_) => getIt<JtFlotaCubit>()..cargar(), child: const _JtFlotaView());
  }
}

class _JtFlotaView extends StatelessWidget {
  const _JtFlotaView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JtFlotaCubit, JtFlotaState>(
      builder: (BuildContext context, JtFlotaState state) {
        final JtFlotaCubit cubit = context.read<JtFlotaCubit>();
        return ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Flota',
                subtitulo: state.carga == CargaJefatura.listo ? '${state.enServicio} en servicio ahora' : null,
                mostrarAtras: false,
                acciones: const <Widget>[SelectorModoChip()],
                inferior: _Controles(state: state),
              ),
              Expanded(
                child: JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: state.vista == VistaFlota.mapa
                      ? JtFlotaMapa(
                          vehiculos: state.visibles,
                          onTap: (JtVehiculoFlota v) => mostrarVehiculoFlota(context, v),
                        )
                      : RefreshIndicator(
                          onRefresh: cubit.cargar,
                          color: AppColors.primary,
                          child: _Lista(items: state.visibles),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Controles extends StatelessWidget {
  const _Controles({required this.state});

  final JtFlotaState state;

  @override
  Widget build(BuildContext context) {
    final JtFlotaCubit cubit = context.read<JtFlotaCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: <Widget>[
          SegmentedButton<VistaFlota>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<VistaFlota>>[
              ButtonSegment<VistaFlota>(value: VistaFlota.lista, icon: Icon(Icons.list_rounded), label: Text('Lista')),
              ButtonSegment<VistaFlota>(value: VistaFlota.mapa, icon: Icon(Icons.map_outlined), label: Text('Mapa')),
            ],
            selected: <VistaFlota>{state.vista},
            onSelectionChanged: (Set<VistaFlota> s) => cubit.cambiarVista(s.first),
          ),
          const Spacer(),
          FilterChip(
            label: const Text('En servicio'),
            selected: state.soloEnServicio,
            showCheckmark: false,
            selectedColor: AppColors.success.withValues(alpha: 0.15),
            onSelected: (bool v) => cubit.soloEnServicio(valor: v),
          ),
        ],
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.items});

  final List<JtVehiculoFlota> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const <Widget>[
          SizedBox(height: 48),
          AppEmptyState(icon: Icons.airport_shuttle_outlined, title: 'Sin vehículos'),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const JefaturaDivisor(),
      itemBuilder: (BuildContext context, int i) => JefaturaVehiculoTile(
        vehiculo: items[i].vehiculo,
        avisos: _avisos(items[i]),
        onTap: () => mostrarVehiculoFlota(context, items[i]),
      ),
    );
  }

  static List<AppBadgeEstilo> _avisos(JtVehiculoFlota v) {
    final DateTime? ts = v.ubicacion?.timestamp;
    return <AppBadgeEstilo>[
      if (v.enCurso != null) AppBadgeEstilo.ok('En servicio'),
      if (ts == null)
        AppBadgeEstilo.neutro('Sin GPS')
      else if (v.gpsReciente)
        AppBadgeEstilo.ok('GPS ${antiguedad(ts)}')
      else
        AppBadgeEstilo.aviso('GPS ${antiguedad(ts)}'),
      if (v.traslados.isNotEmpty) AppBadgeEstilo.neutro('${v.traslados.length} hoy'),
    ];
  }
}
