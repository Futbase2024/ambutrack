import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/jt_traslados_cubit.dart';
import '../utils/jt_formato.dart';

/// Día, búsqueda y filtro por estado bajo la cabecera de Traslados
class JtTrasladosFiltros extends StatelessWidget {
  const JtTrasladosFiltros({super.key, required this.state});

  final JtTrasladosState state;

  @override
  Widget build(BuildContext context) {
    final JtTrasladosCubit cubit = context.read<JtTrasladosCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _SelectorDia(fecha: state.fecha),
          const SizedBox(height: 8),
          TextField(
            onChanged: cubit.buscar,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Paciente, código, vehículo, conductor...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                _Chip(etiqueta: 'Todos (${state.contar(null)})', activo: state.grupo == null, grupo: null),
                for (final GrupoTraslado g in GrupoTraslado.values)
                  _Chip(etiqueta: '${g.etiqueta} (${state.contar(g)})', activo: state.grupo == g, grupo: g),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.etiqueta, required this.activo, required this.grupo});

  final String etiqueta;
  final bool activo;
  final GrupoTraslado? grupo;

  @override
  Widget build(BuildContext context) {
    final Color color = grupo?.color ?? AppColors.primary;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(etiqueta),
        selected: activo,
        showCheckmark: false,
        selectedColor: color.withValues(alpha: 0.15),
        side: BorderSide(color: activo ? color : AppColors.outline),
        labelStyle: AppTextStyles.caption.copyWith(color: activo ? AppColors.onSurface : AppColors.onSurfaceMuted),
        onSelected: (_) => context.read<JtTrasladosCubit>().elegirGrupo(grupo),
      ),
    );
  }
}

class _SelectorDia extends StatelessWidget {
  const _SelectorDia({required this.fecha});

  final DateTime fecha;

  @override
  Widget build(BuildContext context) {
    final JtTrasladosCubit cubit = context.read<JtTrasladosCubit>();
    final DateTime hoy = DateTime.now();
    final bool esHoy = fecha.year == hoy.year && fecha.month == hoy.month && fecha.day == hoy.day;
    final String texto = DateFormat("EEE d 'de' MMMM", 'es').format(fecha);
    return Row(
      children: <Widget>[
        IconButton(
          onPressed: () => cubit.cambiarDia(-1),
          icon: const Icon(Icons.chevron_left_rounded),
          tooltip: 'Día anterior',
        ),
        Expanded(
          child: Text(
            esHoy ? 'Hoy · $texto' : texto,
            textAlign: TextAlign.center,
            style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
          ),
        ),
        if (!esHoy) TextButton(onPressed: cubit.irAHoy, child: const Text('Hoy')),
        IconButton(
          onPressed: () => cubit.cambiarDia(1),
          icon: const Icon(Icons.chevron_right_rounded),
          tooltip: 'Día siguiente',
        ),
      ],
    );
  }
}
