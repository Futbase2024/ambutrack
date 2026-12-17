import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../cubit/taller_nueva_orden_cubit.dart';
import '../utils/taller_formato.dart';
import 'taller_campos.dart';

/// Hoja "Crear orden de reparación" a partir de [averia]. Devuelve la orden creada o null
Future<OrdenReparacionEntity?> crearOrdenDesdeAveria(BuildContext context, IncidenciaVehiculoEntity averia) {
  return showModalBottomSheet<OrdenReparacionEntity>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<TallerNuevaOrdenCubit>(
      create: (_) => getIt<TallerNuevaOrdenCubit>()..cargar(),
      child: _CrearOrdenSheet(averia: averia),
    ),
  );
}

class _CrearOrdenSheet extends StatefulWidget {
  const _CrearOrdenSheet({required this.averia});

  final IncidenciaVehiculoEntity averia;

  @override
  State<_CrearOrdenSheet> createState() => _CrearOrdenSheetState();
}

class _CrearOrdenSheetState extends State<_CrearOrdenSheet> {
  late final TextEditingController _diagnostico = TextEditingController(
    text: '${widget.averia.titulo}\n\n${widget.averia.descripcion}'.trim(),
  );
  late PrioridadOrdenReparacion _prioridad = prioridadOrdenDeAveria(widget.averia.prioridad);
  String? _tallerId;
  late String? _mecanicoId = widget.averia.asignadoA;

  @override
  void dispose() {
    _diagnostico.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    final TallerNuevaOrdenCubit cubit = context.read<TallerNuevaOrdenCubit>();
    final NavigatorState navigator = Navigator.of(context);
    final OrdenReparacionEntity? creada = await cubit.crear(
      averia: widget.averia,
      prioridad: _prioridad,
      diagnostico: _diagnostico.text,
      tallerId: _tallerId,
      mecanico: cubit.state.mecanicos.where((MecanicoTallerEntity m) => m.id == _mecanicoId).firstOrNull,
    );
    if (!mounted) {
      return;
    }
    if (creada != null) {
      navigator.pop(creada);
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: 'Error',
      message: cubit.state.error ?? 'No se ha podido crear la orden.',
      icon: Icons.error_outline,
      iconColor: AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final TallerNuevaOrdenState state = context.watch<TallerNuevaOrdenCubit>().state;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const TallerCabeceraSheet(titulo: 'Crear orden de reparación'),
              const Text(
                'La avería pasará a "En reparación" y se avisará al mecánico asignado.',
                style: JefaturaTexto.labelSm,
              ),
              const SizedBox(height: 16),
              if (state.carga == CargaJefatura.cargando)
                const LinearProgressIndicator(color: AppColors.primary)
              else
                _Selectores(
                  state: state,
                  tallerId: _tallerId,
                  mecanicoId: _mecanicoId,
                  onTaller: (String? v) => setState(() => _tallerId = v),
                  onMecanico: (String? v) => setState(() => _mecanicoId = v),
                ),
              const SizedBox(height: 12),
              const TallerEtiqueta('Prioridad'),
              _Prioridad(valor: _prioridad, onChanged: (PrioridadOrdenReparacion p) => setState(() => _prioridad = p)),
              const SizedBox(height: 12),
              const TallerEtiqueta('Diagnóstico'),
              TextField(
                controller: _diagnostico,
                minLines: 3,
                maxLines: 6,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => setState(() {}),
                decoration: decoracionTaller('Qué le pasa al vehículo'),
              ),
              const SizedBox(height: 16),
              TallerBotonPrincipal(
                texto: 'Crear orden',
                icono: Icons.add,
                onPressed: state.guardando || _diagnostico.text.trim().isEmpty ? null : _crear,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Selectores extends StatelessWidget {
  const _Selectores({
    required this.state,
    required this.tallerId,
    required this.mecanicoId,
    required this.onTaller,
    required this.onMecanico,
  });

  final TallerNuevaOrdenState state;
  final String? tallerId;
  final String? mecanicoId;
  final ValueChanged<String?> onTaller;
  final ValueChanged<String?> onMecanico;

  @override
  Widget build(BuildContext context) {
    final bool tallerValido = state.talleres.any((TallerEntity t) => t.id == tallerId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const TallerEtiqueta('Taller'),
        DropdownButtonFormField<String?>(
          initialValue: tallerValido ? tallerId : null,
          isExpanded: true,
          decoration: decoracionTaller('Sin especificar'),
          items: <DropdownMenuItem<String?>>[
            const DropdownMenuItem<String?>(child: Text('Sin especificar')),
            for (final TallerEntity t in state.talleres)
              DropdownMenuItem<String?>(
                value: t.id,
                child: Text(t.nombre, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onTaller,
        ),
        const SizedBox(height: 12),
        const TallerEtiqueta('Mecánico'),
        DropdownButtonFormField<String?>(
          initialValue: state.mecanicos.any((MecanicoTallerEntity m) => m.id == mecanicoId) ? mecanicoId : null,
          isExpanded: true,
          decoration: decoracionTaller('Sin asignar'),
          items: <DropdownMenuItem<String?>>[
            const DropdownMenuItem<String?>(child: Text('Sin asignar')),
            for (final MecanicoTallerEntity m in state.mecanicos)
              DropdownMenuItem<String?>(
                value: m.id,
                child: Text(m.nombre, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onMecanico,
        ),
      ],
    );
  }
}

class _Prioridad extends StatelessWidget {
  const _Prioridad({required this.valor, required this.onChanged});

  final PrioridadOrdenReparacion valor;
  final ValueChanged<PrioridadOrdenReparacion> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: <Widget>[
        for (final PrioridadOrdenReparacion p in PrioridadOrdenReparacion.values)
          ChoiceChip(
            label: Text(p.displayName),
            selected: p == valor,
            onSelected: (_) => onChanged(p),
            selectedColor: AppColors.primary.withValues(alpha: 0.15),
            labelStyle: JefaturaTexto.labelMd.copyWith(color: p == valor ? AppColors.primary : AppColors.onSurface),
          ),
      ],
    );
  }
}
