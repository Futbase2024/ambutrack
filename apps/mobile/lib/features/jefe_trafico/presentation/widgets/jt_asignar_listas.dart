import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../cubit/jt_asignar_cubit.dart';

/// Lista de conductores posibles (técnicos en turno o todo el personal)
class JtListaConductores extends StatelessWidget {
  const JtListaConductores({super.key, required this.state, required this.filtro});

  final JtAsignarState state;
  final String filtro;

  @override
  Widget build(BuildContext context) {
    final JtAsignarCubit cubit = context.read<JtAsignarCubit>();
    final String q = filtro.trim().toUpperCase();
    final List<JtCandidato> lista = state.candidatos.where((JtCandidato c) => c.nombre.contains(q)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SwitchListTile(
          value: state.todoElPersonal,
          onChanged: (bool v) => cubit.verTodoElPersonal(todos: v),
          contentPadding: EdgeInsets.zero,
          activeThumbColor: AppColors.primary,
          title: Text('Ver todo el personal', style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
          subtitle: Text(
            state.todoElPersonal ? 'Personal activo de la empresa' : 'Solo técnicos con turno ahora o en 2 h',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ),
        Expanded(
          child: lista.isEmpty
              ? const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: JefaturaVacio('No hay personal que coincida. Prueba con "Ver todo el personal".'),
                )
              : ListView.builder(
                  itemCount: lista.length,
                  itemBuilder: (BuildContext context, int i) => _Opcion(
                    titulo: lista[i].nombre,
                    detalle: lista[i].detalle,
                    seleccionado: lista[i].id == state.conductorId,
                    onTap: () => cubit.elegirConductor(lista[i].id),
                  ),
                ),
        ),
      ],
    );
  }
}

/// Lista de vehículos operativos
class JtListaVehiculos extends StatelessWidget {
  const JtListaVehiculos({super.key, required this.state, required this.filtro});

  final JtAsignarState state;
  final String filtro;

  @override
  Widget build(BuildContext context) {
    final JtAsignarCubit cubit = context.read<JtAsignarCubit>();
    final String q = filtro.trim().toUpperCase();
    final List<VehiculoEntity> lista = state.vehiculos
        .where((VehiculoEntity v) => etiquetaVehiculo(v).toUpperCase().contains(q))
        .toList();
    if (lista.isEmpty) {
      return const JefaturaVacio('No hay vehículos operativos que coincidan.');
    }
    return ListView.builder(
      itemCount: lista.length,
      itemBuilder: (BuildContext context, int i) => _Opcion(
        titulo: etiquetaVehiculo(lista[i]),
        detalle: lista[i].tipoVehiculo.isEmpty ? null : lista[i].tipoVehiculo,
        seleccionado: lista[i].id == state.vehiculoId,
        onTap: () => cubit.elegirVehiculo(lista[i].id),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({required this.titulo, required this.seleccionado, required this.onTap, this.detalle});

  final String titulo;
  final String? detalle;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String? d = detalle;
    return ListTile(
      onTap: onTap,
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      tileColor: seleccionado ? AppColors.primarySoft : null,
      leading: Icon(
        seleccionado ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
        color: seleccionado ? AppColors.primary : AppColors.onSurfaceMuted,
      ),
      title: Text(titulo, style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
      subtitle: d == null ? null : Text(d, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
    );
  }
}
