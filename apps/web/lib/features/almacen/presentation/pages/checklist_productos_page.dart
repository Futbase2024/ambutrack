import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/checklist_productos_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/checklist_productos/checklist_producto_fila.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Nombre legible del tipo de checklist
String nombreTipoChecklist(String tipo) => switch (tipo) {
  'preServicio' => 'Pre-servicio',
  'postServicio' => 'Post-servicio',
  'mensual' => 'Mensual',
  _ => tipo,
};

/// Enlace de los ítems del checklist de vehículo con productos (`/almacen/checklist-productos`).
/// Un ítem enlazado que la tripulación marca como ausente pide reposición a farmacia sin pasos extra.
class ChecklistProductosPage extends StatelessWidget {
  const ChecklistProductosPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthState auth = context.watch<AuthBloc>().state;
    final bool admin = auth is AuthAuthenticated && UserRole.fromString(auth.user.rol).isAdmin;
    return SafeArea(
      child: BlocProvider<ChecklistProductosCubit>(
        create: (BuildContext _) => ChecklistProductosCubit(getIt<ReposicionRepository>())..cargar(),
        child: Scaffold(
          backgroundColor: AppColors.surfacePage,
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Cabecera(admin: admin),
                const SizedBox(height: 16),
                const _Filtros(),
                const SizedBox(height: 16),
                Expanded(child: _Lista(editable: admin)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.admin});

  final bool admin;

  @override
  Widget build(BuildContext context) {
    final ChecklistProductosState s = context.watch<ChecklistProductosCubit>().state;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Checklist ↔ productos', style: AppTypography.pageTitle),
              const SizedBox(height: 4),
              Text(
                'Enlaza cada ítem del checklist con su producto: si la tripulación lo marca como ausente, se pide '
                'reposición a farmacia. ${s.enlazados} de ${s.items.length} ítems enlazados.'
                '${admin ? '' : ' Solo administración puede cambiar los enlaces.'}',
                style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Actualizar',
          icon: const Icon(Icons.refresh, color: AppColors.primary),
          onPressed: () => context.read<ChecklistProductosCubit>().cargar(),
        ),
      ],
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros();

  @override
  Widget build(BuildContext context) {
    final ChecklistProductosCubit cubit = context.read<ChecklistProductosCubit>();
    final ChecklistProductosState s = context.watch<ChecklistProductosCubit>().state;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        ChoiceChip(
          label: const Text('Todos'),
          selected: s.tipo == null,
          selectedColor: AppColors.primarySoft,
          onSelected: (_) => cubit.filtrarTipo(null),
        ),
        for (final String t in s.tipos)
          ChoiceChip(
            label: Text(nombreTipoChecklist(t)),
            selected: s.tipo == t,
            selectedColor: AppColors.primarySoft,
            onSelected: (_) => cubit.filtrarTipo(t),
          ),
        FilterChip(
          label: const Text('Solo sin enlazar'),
          selected: s.soloSinEnlazar,
          selectedColor: AppColors.primarySoft,
          onSelected: (_) => cubit.alternarSoloSinEnlazar(),
        ),
        SizedBox(
          width: 260,
          child: TextField(
            onChanged: cubit.buscar,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              isDense: true,
              prefixIcon: Icon(Icons.search, size: 20),
              hintText: 'Buscar ítem o categoría',
              border: OutlineInputBorder(),
            ),
          ),
        ),
      ],
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.editable});

  final bool editable;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChecklistProductosCubit, ChecklistProductosState>(
      builder: (BuildContext context, ChecklistProductosState state) {
        if (state.cargando && state.items.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final String? error = state.error;
        final List<ItemChecklistProductoEntity> visibles = state.visibles;
        if (error != null || visibles.isEmpty) {
          return Center(
            child: Text(
              error ?? 'No hay ítems con estos filtros',
              style: AppTypography.tableCell.copyWith(color: error == null ? AppColors.onSurfaceMuted : AppColors.error),
            ),
          );
        }
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.outline),
          ),
          child: ListView.separated(
            itemCount: visibles.length,
            separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.outline),
            itemBuilder: (BuildContext _, int i) => ChecklistProductoFila(
              item: visibles[i],
              productos: state.productos,
              editable: editable,
              guardando: state.guardandoId == visibles[i].id,
            ),
          ),
        );
      },
    );
  }
}
