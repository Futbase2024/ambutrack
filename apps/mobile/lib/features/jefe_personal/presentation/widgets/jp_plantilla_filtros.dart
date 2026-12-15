import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/jp_plantilla_cubit.dart';
import 'jp_formato.dart';

/// Hoja para filtrar por base (o quitar el filtro)
Future<void> _elegirBase(BuildContext context, JpPlantillaCubit cubit) async {
  final List<String> bases = cubit.state.bases;
  final String? actual = cubit.state.base;
  final String? elegida = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (BuildContext ctx) => SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text('Filtrar por base', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
          ),
          if (bases.isEmpty) const ListTile(title: Text('Ningún trabajador tiene base asignada')),
          ListTile(
            title: const Text('Todas las bases'),
            trailing: actual == null ? const Icon(Icons.check_rounded, color: AppColors.primary) : null,
            onTap: () => Navigator.of(ctx).pop(''),
          ),
          for (final String b in bases)
            ListTile(
              title: Text(b),
              trailing: actual == b ? const Icon(Icons.check_rounded, color: AppColors.primary) : null,
              onTap: () => Navigator.of(ctx).pop(b),
            ),
        ],
      ),
    ),
  );
  if (elegida != null) {
    cubit.filtrarBase(elegida.isEmpty ? null : elegida);
  }
}

/// Buscador y chips de estado de la plantilla
class JpPlantillaFiltros extends StatelessWidget {
  const JpPlantillaFiltros({super.key});

  @override
  Widget build(BuildContext context) {
    final JpPlantillaCubit cubit = context.read<JpPlantillaCubit>();
    final EstadoPersonalHoy? filtro = context.select((JpPlantillaCubit c) => c.state.filtro);
    final String? base = context.select((JpPlantillaCubit c) => c.state.base);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          onChanged: cubit.buscar,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Buscar por nombre, categoría o base...',
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.onSurfaceMuted),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.outline),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              _FiltroChip(etiqueta: 'Todos', activo: filtro == null && base == null, onTap: cubit.quitarFiltro),
              for (final EstadoPersonalHoy e in EstadoPersonalHoy.values) ...<Widget>[
                const SizedBox(width: 8),
                _FiltroChip(
                  etiqueta: JpFormato.etiquetaPersonal(e),
                  activo: filtro == e,
                  onTap: () => cubit.filtrar(e),
                ),
              ],
              const SizedBox(width: 8),
              _FiltroChip(
                etiqueta: base ?? 'Base',
                icono: Icons.expand_more_rounded,
                activo: base != null,
                onTap: () => _elegirBase(context, cubit),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FiltroChip extends StatelessWidget {
  const _FiltroChip({required this.etiqueta, required this.activo, required this.onTap, this.icono});

  final String etiqueta;
  final IconData? icono;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: activo,
      button: true,
      child: Material(
        color: activo ? AppColors.primary : AppColors.surface,
        shape: StadiumBorder(side: activo ? BorderSide.none : const BorderSide(color: AppColors.outline)),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  etiqueta,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: activo ? Colors.white : AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (icono != null) Icon(icono, size: 18, color: activo ? Colors.white : AppColors.onSurface),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
