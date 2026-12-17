import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/solicitudes_reposicion_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/reposicion/pedido_reposicion_grupo.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/reposicion/solicitud_reposicion_fila.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

/// Bandeja de solicitudes de reposición que envían los técnicos desde la app móvil
class SolicitudesReposicionPage extends StatelessWidget {
  const SolicitudesReposicionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocProvider<SolicitudesReposicionCubit>(
        create: (BuildContext _) => SolicitudesReposicionCubit(getIt<ReposicionRepository>())..cargar(),
        child: const Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Cabecera(),
                SizedBox(height: 16),
                Expanded(child: _Lista()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    final SolicitudesReposicionCubit cubit = context.read<SolicitudesReposicionCubit>();
    final EstadoSolicitudReposicion? filtro = context.select(
      (SolicitudesReposicionCubit c) => c.state.filtro,
    );
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          'Solicitudes de reposición',
          style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.onSurface),
        ),
        for (final EstadoSolicitudReposicion? e in <EstadoSolicitudReposicion?>[
          EstadoSolicitudReposicion.pendiente,
          EstadoSolicitudReposicion.preparada,
          EstadoSolicitudReposicion.servida,
          EstadoSolicitudReposicion.rechazada,
          null,
        ])
          ChoiceChip(
            label: Text(e?.nombre ?? 'Todas'),
            selected: filtro == e,
            selectedColor: AppColors.primarySoft,
            onSelected: (_) => cubit.cambiarFiltro(e),
          ),
        IconButton(
          tooltip: 'Actualizar',
          icon: const Icon(Icons.refresh, color: AppColors.primary),
          onPressed: cubit.cargar,
        ),
      ],
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SolicitudesReposicionCubit, SolicitudesReposicionState>(
      builder: (BuildContext context, SolicitudesReposicionState state) {
        if (state.cargando && state.solicitudes.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final String? error = state.error;
        if (error != null || state.solicitudes.isEmpty) {
          return Center(
            child: Text(
              error ?? 'No hay solicitudes',
              style: GoogleFonts.inter(fontSize: 14, color: error == null ? AppColors.onSurfaceMuted : AppColors.error),
            ),
          );
        }
        final List<GrupoSolicitudesReposicion> grupos = GrupoSolicitudesReposicion.agrupar(state.solicitudes);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.outline),
          ),
          child: ListView.separated(
            itemCount: grupos.length,
            separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.outline),
            itemBuilder: (BuildContext _, int i) => grupos[i].esPedido
                ? PedidoReposicionGrupo(grupo: grupos[i])
                : SolicitudReposicionFila(solicitud: grupos[i].primera),
          ),
        );
      },
    );
  }
}
