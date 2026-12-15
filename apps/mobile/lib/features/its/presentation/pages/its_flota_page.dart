import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/its_flota_cubit.dart';
import '../utils/its_formato.dart';
import '../widgets/its_estado_tile.dart';

/// Estado de la ITS (Inspección Técnico-Sanitaria) de toda la flota, con filtros por estado
class ItsFlotaPage extends StatelessWidget {
  const ItsFlotaPage({super.key, required this.rutaBase});

  /// Ruta de esta pantalla en el modo actual (el detalle es `rutaBase/:vehiculoId`)
  final String rutaBase;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ItsFlotaCubit>(
      create: (_) => getIt<ItsFlotaCubit>()..cargar(),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            const AppCabecera(
              titulo: 'ITS de la flota',
              subtitulo: 'Inspección técnico-sanitaria',
              inferior: _Filtros(),
            ),
            Expanded(
              child: SafeArea(top: false, child: _Cuerpo(rutaBase: rutaBase)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.rutaBase});

  final String rutaBase;

  Future<void> _abrir(BuildContext context, String vehiculoId) async {
    await context.push<void>('$rutaBase/$vehiculoId');
    if (context.mounted) {
      await context.read<ItsFlotaCubit>().cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ItsFlotaCubit, ItsFlotaState>(
      builder: (BuildContext context, ItsFlotaState state) {
        final ItsFlotaCubit cubit = context.read<ItsFlotaCubit>();
        final List<ItsEstadoVehiculoEntity> visibles = state.visibles;
        return JefaturaCargaView(
          carga: state.carga,
          error: state.error,
          onReintentar: cubit.cargar,
          child: RefreshIndicator(
            onRefresh: cubit.cargar,
            color: AppColors.primary,
            child: visibles.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const <Widget>[
                      SizedBox(height: 48),
                      AppEmptyState(icon: Icons.verified_outlined, title: 'No hay vehículos en este filtro'),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: visibles.length,
                    separatorBuilder: (_, _) => const JefaturaDivisor(),
                    itemBuilder: (BuildContext context, int i) =>
                        ItsEstadoTile(estado: visibles[i], onTap: () => _abrir(context, visibles[i].vehiculoId)),
                  ),
          ),
        );
      },
    );
  }
}

/// Buscador + chips de estado con contador
class _Filtros extends StatelessWidget {
  const _Filtros();

  @override
  Widget build(BuildContext context) {
    final ItsFlotaState state = context.watch<ItsFlotaCubit>().state;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        children: <Widget>[
          const _Buscador(),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final FiltroIts f in FiltroIts.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        state.carga == CargaJefatura.listo ? '${f.etiqueta} (${state.contar(f)})' : f.etiqueta,
                      ),
                      selected: f == state.filtro,
                      selectedColor: AppColors.primarySoft,
                      onSelected: (_) => context.read<ItsFlotaCubit>().filtrar(f),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Buscador extends StatelessWidget {
  const _Buscador();

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: context.read<ItsFlotaCubit>().buscar,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Buscar por matrícula, marca o modelo',
        prefixIcon: const Icon(Icons.search_rounded),
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}
