import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_searchable_dropdown.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/cubit/calendario_laboral_cubit.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/cubit/calendario_laboral_state.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Barra superior: trabajador, vista Mes/Año, navegación e impresión
class CalendarioCabecera extends StatelessWidget {
  const CalendarioCabecera({required this.state, required this.onImprimir, super.key});

  final CalendarioLaboralState state;

  /// null si aún no hay calendario cargado
  final VoidCallback? onImprimir;

  @override
  Widget build(BuildContext context) {
    final CalendarioLaboralCubit cubit = context.read<CalendarioLaboralCubit>();
    final bool hayPersona = state.persona != null;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340, minWidth: 240),
          child: AppSearchableDropdown<String>(
            value: state.persona?.id,
            label: 'Trabajador',
            hint: state.cargandoPersonal ? 'Cargando personal…' : 'Busca por nombre o DNI',
            prefixIcon: Icons.person_search_outlined,
            enabled: !state.cargandoPersonal,
            items: <AppSearchableDropdownItem<String>>[
              for (final PersonalEntity p in state.personal)
                AppSearchableDropdownItem<String>(
                  value: p.id,
                  label: _etiqueta(p),
                  icon: p.activo ? Icons.person_outline : Icons.person_off_outlined,
                  iconColor: p.activo ? AppColors.primary : AppColors.gray400,
                ),
            ],
            onChanged: (String? id) =>
                cubit.seleccionar(state.personal.where((PersonalEntity p) => p.id == id).firstOrNull),
          ),
        ),
        // Ancho fijo: dentro del Wrap el botón calculaba mal su ancho y partía "Mes"
        SizedBox(
          width: 220,
          child: SegmentedButton<VistaCalendario>(
            segments: const <ButtonSegment<VistaCalendario>>[
              ButtonSegment<VistaCalendario>(
                value: VistaCalendario.mes,
                label: Text('Mes', maxLines: 1, softWrap: false),
                icon: Icon(Icons.calendar_view_month),
              ),
              ButtonSegment<VistaCalendario>(
                value: VistaCalendario.anio,
                label: Text('Año', maxLines: 1, softWrap: false),
                icon: Icon(Icons.calendar_today_outlined),
              ),
            ],
            showSelectedIcon: false,
            selected: <VistaCalendario>{state.vista},
            onSelectionChanged: (Set<VistaCalendario> v) => cubit.cambiarVista(v.first),
          ),
        ),
        _Navegacion(state: state, enabled: hayPersona),
        FilledButton.icon(
          onPressed: onImprimir,
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
          label: const Text('Imprimir PDF'),
        ),
      ],
    );
  }

  static String _etiqueta(PersonalEntity p) {
    final String nombre = p.nombreCompleto.toUpperCase();
    final String baja = p.activo ? '' : ' (baja en la empresa)';
    final String dni = p.dni?.trim() ?? '';
    final String conDni = dni.isEmpty ? '' : ' · $dni';
    return '$nombre$conDni$baja';
  }
}

/// ‹ Diciembre 2026 › Hoy
class _Navegacion extends StatelessWidget {
  const _Navegacion({required this.state, required this.enabled});

  final CalendarioLaboralState state;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final CalendarioLaboralCubit cubit = context.read<CalendarioLaboralCubit>();
    final String titulo = state.vista == VistaCalendario.mes
        ? '${CalendarioEstilo.meses[state.mes - 1]} ${state.anio}'
        : 'Año ${state.anio}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          tooltip: 'Anterior',
          onPressed: enabled ? cubit.anterior : null,
          icon: const Icon(Icons.chevron_left),
        ),
        SizedBox(
          width: 150,
          child: Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
        ),
        IconButton(
          tooltip: 'Siguiente',
          onPressed: enabled ? cubit.siguiente : null,
          icon: const Icon(Icons.chevron_right),
        ),
        const SizedBox(width: 4),
        OutlinedButton(onPressed: enabled ? cubit.hoy : null, child: const Text('Hoy')),
      ],
    );
  }
}
