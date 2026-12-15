import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_searchable_dropdown.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/vehiculo_habitual.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 3: confirmar o cambiar el vehículo de cada persona para sus turnos del mes
class PasoVehiculos extends StatelessWidget {
  const PasoVehiculos({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportacionCuadranteCubit, ImportacionCuadranteState>(
      builder: (BuildContext context, ImportacionCuadranteState state) {
        if (state.operacion == OperacionImportacion.cargando) {
          return const AppLoadingIndicator(message: 'Buscando el vehículo habitual de cada persona...');
        }
        final List<VehiculoImportableEntity> todos = state.datos?.vehiculos ?? const <VehiculoImportableEntity>[];
        final Map<String, VehiculoImportableEntity> porId = <String, VehiculoImportableEntity>{
          for (final VehiculoImportableEntity v in todos) v.id: v,
        };
        final List<AppSearchableDropdownItem<String>> opciones = <AppSearchableDropdownItem<String>>[
          for (final VehiculoImportableEntity v in todos)
            if (!v.deBaja)
              AppSearchableDropdownItem<String>(
                value: v.id,
                label: v.enReparacion ? '${v.matricula} (en reparación)' : v.matricula,
              ),
        ];
        final Map<String, String> nombres = <String, String>{
          for (final PersonaImportableEntity p in state.datos?.personal ?? const <PersonaImportableEntity>[])
            p.id: p.nombreCompleto.toUpperCase(),
        };
        final List<String> personas = state.personasConTurnos;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.paddingXl, AppSizes.padding, AppSizes.paddingXl, 0),
              child: Text(
                'Se propone el vehículo que cada persona ha llevado más en los últimos '
                '${CalculadorVehiculoHabitual.diasHistorial} días. Compruébalo o cámbialo: se pondrá en todos '
                'sus turnos del mes. ${state.vehiculos.length} de ${personas.length} personas con vehículo.',
                style: const TextStyle(color: AppColors.gray700),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSizes.paddingXl),
                itemCount: personas.length,
                separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.outline),
                itemBuilder: (BuildContext context, int i) {
                  final String id = personas[i];
                  return _FilaVehiculo(
                    personalId: id,
                    nombre: nombres[id] ?? id,
                    habitual: state.habituales[id],
                    elegido: state.vehiculos[id],
                    vehiculos: porId,
                    opciones: opciones,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FilaVehiculo extends StatelessWidget {
  const _FilaVehiculo({
    required this.personalId,
    required this.nombre,
    required this.habitual,
    required this.elegido,
    required this.vehiculos,
    required this.opciones,
  });

  final String personalId;
  final String nombre;
  final VehiculoHabitual? habitual;
  final String? elegido;
  final Map<String, VehiculoImportableEntity> vehiculos;
  final List<AppSearchableDropdownItem<String>> opciones;

  @override
  Widget build(BuildContext context) {
    final (String texto, Color color) = _estado();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.spacingSmall),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 280,
            child: Text(
              nombre,
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.gray900),
            ),
          ),
          Expanded(
            child: _Historial(habitual: habitual, vehiculos: vehiculos),
          ),
          SizedBox(
            width: 150,
            child: _Badge(texto: texto, color: color),
          ),
          SizedBox(
            width: 240,
            child: AppSearchableDropdown<String>(
              value: elegido,
              items: opciones,
              hint: 'Sin vehículo',
              searchHint: 'Buscar matrícula...',
              onChanged: (String? v) => context.read<ImportacionCuadranteCubit>().elegirVehiculo(personalId, v),
            ),
          ),
        ],
      ),
    );
  }

  (String, Color) _estado() {
    final VehiculoHabitual? h = habitual;
    if (elegido == null) {
      return ('Sin vehículo', AppColors.gray500);
    }
    if (h != null && h.idVehiculo == elegido) {
      return ('El de siempre', AppColors.success);
    }
    return ('Cambiado', AppColors.secondary);
  }
}

/// Vehículo habitual y otros que ha llevado
class _Historial extends StatelessWidget {
  const _Historial({required this.habitual, required this.vehiculos});

  final VehiculoHabitual? habitual;
  final Map<String, VehiculoImportableEntity> vehiculos;

  String _matricula(String id) {
    final VehiculoImportableEntity? v = vehiculos[id];
    if (v == null) {
      return 'vehículo eliminado';
    }
    return v.deBaja ? '${v.matricula} (de baja)' : v.matricula;
  }

  @override
  Widget build(BuildContext context) {
    final VehiculoHabitual? h = habitual;
    if (h == null) {
      return const Text(
        'Sin turnos anteriores con vehículo',
        style: TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray500),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Antes: ${_matricula(h.idVehiculo)} · ${h.turnos} de ${h.total} turnos',
          style: const TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray800),
        ),
        if (h.otros.isNotEmpty)
          Text(
            'También: ${h.otros.map(_matricula).join(', ')}',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: AppSizes.fontXs, color: AppColors.gray500),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Text(
            texto,
            style: TextStyle(fontSize: AppSizes.fontXs, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ),
    );
  }
}
