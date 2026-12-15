import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../cubit/jt_asignar_cubit.dart';
import 'jt_asignar_listas.dart';

/// Conductor y vehículo elegidos en la hoja de asignación
class JtAsignacion {
  const JtAsignacion({required this.conductorId, required this.vehiculo});

  final String conductorId;
  final VehiculoEntity vehiculo;
}

/// Hoja "Asignar conductor y vehículo". Devuelve la elección o null si se cierra
Future<JtAsignacion?> elegirAsignacion(BuildContext context, {required TrasladoEntity traslado}) {
  return showModalBottomSheet<JtAsignacion>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    isDismissible: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<JtAsignarCubit>(
      create: (_) =>
          getIt<JtAsignarCubit>()
            ..cargar(conductorActual: traslado.idPersonalConductor, vehiculoActual: traslado.idVehiculo),
      child: const _AsignarSheet(),
    ),
  );
}

enum _Paso { conductor, vehiculo }

class _AsignarSheet extends StatefulWidget {
  const _AsignarSheet();

  @override
  State<_AsignarSheet> createState() => _AsignarSheetState();
}

class _AsignarSheetState extends State<_AsignarSheet> {
  _Paso _paso = _Paso.conductor;
  String _filtro = '';

  void _confirmar(JtAsignarState state) {
    final String? conductor = state.conductorId;
    final VehiculoEntity? vehiculo = state.vehiculo;
    if (conductor != null && vehiculo != null) {
      Navigator.of(context).pop(JtAsignacion(conductorId: conductor, vehiculo: vehiculo));
    }
  }

  void _cambiarPaso(_Paso paso) => setState(() {
    _paso = paso;
    _filtro = '';
  });

  @override
  Widget build(BuildContext context) {
    final JtAsignarState state = context.watch<JtAsignarCubit>().state;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const _Cabecera(),
              const SizedBox(height: 12),
              _Pasos(paso: _paso, onCambiar: _cambiarPaso),
              const SizedBox(height: 12),
              _Buscador(paso: _paso, onChanged: (String v) => setState(() => _filtro = v)),
              const SizedBox(height: 8),
              Expanded(
                child: JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: () => context.read<JtAsignarCubit>().verTodoElPersonal(todos: state.todoElPersonal),
                  child: _paso == _Paso.conductor
                      ? JtListaConductores(state: state, filtro: _filtro)
                      : JtListaVehiculos(state: state, filtro: _filtro),
                ),
              ),
              const SizedBox(height: 12),
              _Resumen(state: state),
              const SizedBox(height: 12),
              _BotonAsignar(onPressed: state.completo ? () => _confirmar(state) : null),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pasos extends StatelessWidget {
  const _Pasos({required this.paso, required this.onCambiar});

  final _Paso paso;
  final ValueChanged<_Paso> onCambiar;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<_Paso>(
      showSelectedIcon: false,
      segments: const <ButtonSegment<_Paso>>[
        ButtonSegment<_Paso>(value: _Paso.conductor, label: Text('Conductor')),
        ButtonSegment<_Paso>(value: _Paso.vehiculo, label: Text('Vehículo')),
      ],
      selected: <_Paso>{paso},
      onSelectionChanged: (Set<_Paso> s) => onCambiar(s.first),
    );
  }
}

class _Buscador extends StatelessWidget {
  const _Buscador({required this.paso, required this.onChanged});

  final _Paso paso;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: ValueKey<_Paso>(paso),
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: paso == _Paso.conductor ? 'Buscar por nombre' : 'Buscar por indicativo o matrícula',
        prefixIcon: const Icon(Icons.search_rounded),
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _BotonAsignar extends StatelessWidget {
  const _BotonAsignar({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.save),
      label: const Text('Asignar'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text('Asignar traslado', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded),
          color: AppColors.onSurfaceMuted,
          tooltip: 'Cerrar',
        ),
      ],
    );
  }
}

/// Conductor y vehículo elegidos hasta ahora
class _Resumen extends StatelessWidget {
  const _Resumen({required this.state});

  final JtAsignarState state;

  @override
  Widget build(BuildContext context) {
    String? conductor;
    for (final JtCandidato c in state.candidatos) {
      if (c.id == state.conductorId) {
        conductor = c.nombre;
      }
    }
    final VehiculoEntity? v = state.vehiculo;
    final String texto = '${conductor ?? 'Elige conductor'} · ${v == null ? 'Elige vehículo' : etiquetaVehiculo(v)}';
    return Text(
      texto,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
    );
  }
}
