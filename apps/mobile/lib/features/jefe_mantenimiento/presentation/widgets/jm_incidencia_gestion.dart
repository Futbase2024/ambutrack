import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/jm_incidencia_detalle_cubit.dart';
import '../utils/jm_formato.dart';

/// Cambio de estado + solución aplicada.
///
/// Si [esPropia] (la reportó quien gestiona), los estados que cierran
/// (Resuelta, Cerrada) quedan bloqueados: la cierra otro jefe o el admin.
class JmIncidenciaGestion extends StatefulWidget {
  const JmIncidenciaGestion({super.key, required this.incidencia, required this.esPropia});

  final IncidenciaVehiculoEntity incidencia;
  final bool esPropia;

  @override
  State<JmIncidenciaGestion> createState() => _JmIncidenciaGestionState();
}

class _JmIncidenciaGestionState extends State<JmIncidenciaGestion> {
  late EstadoIncidencia _estado = widget.incidencia.estado;
  late final TextEditingController _solucion = TextEditingController(text: widget.incidencia.solucionAplicada ?? '');

  @override
  void dispose() {
    _solucion.dispose();
    super.dispose();
  }

  bool get _hayCambios =>
      _estado != widget.incidencia.estado || _solucion.text.trim() != (widget.incidencia.solucionAplicada ?? '').trim();

  bool _bloqueado(EstadoIncidencia e) => widget.esPropia && estadoCierra(e) && e != widget.incidencia.estado;

  Future<void> _guardar() async {
    final JmIncidenciaDetalleCubit cubit = context.read<JmIncidenciaDetalleCubit>();
    final bool ok = await cubit.actualizar(_estado, _solucion.text);
    if (!mounted) {
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: ok ? 'Incidencia actualizada' : 'Error al actualizar',
      message: ok
          ? 'La incidencia ha pasado a "${_estado.nombre}".'
          : cubit.state.error ?? 'No se ha podido actualizar la incidencia.',
      icon: ok ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: ok ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool guardando = context.select((JmIncidenciaDetalleCubit c) => c.state.guardando);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Cambiar estado', style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final EstadoIncidencia e in EstadoIncidencia.values)
              ChoiceChip(
                label: Text(e.nombre),
                selected: _estado == e,
                selectedColor: AppColors.primarySoft,
                onSelected: guardando || _bloqueado(e) ? null : (_) => setState(() => _estado = e),
              ),
          ],
        ),
        if (widget.esPropia) ...<Widget>[const SizedBox(height: 10), const _AvisoPropia()],
        const SizedBox(height: 16),
        TextField(
          controller: _solucion,
          enabled: !guardando,
          minLines: 2,
          maxLines: 5,
          textInputAction: TextInputAction.newline,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Solución aplicada',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: guardando || !_hayCambios ? null : _guardar,
            icon: const Icon(Icons.save),
            label: const Text('Actualizar'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ],
    );
  }
}

class _AvisoPropia extends StatelessWidget {
  const _AvisoPropia();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.info_outline, size: 18, color: AppColors.info),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Esta incidencia la reportaste tú: no puedes marcarla como Resuelta ni Cerrada. '
              'Debe cerrarla otro jefe de mantenimiento o un administrador.',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurface, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado operativo del vehículo con botón para marcarlo operativo / no operativo
class JmVehiculoOperativoCard extends StatelessWidget {
  const JmVehiculoOperativoCard({super.key, required this.vehiculo});

  final VehiculoEntity vehiculo;

  bool get _operativo => vehiculo.estado == VehiculoEstado.activo;

  Future<void> _cambiar(BuildContext context) async {
    final JmIncidenciaDetalleCubit cubit = context.read<JmIncidenciaDetalleCubit>();
    final String etiqueta = etiquetaVehiculo(vehiculo);
    final bool? confirmar = await showProfessionalConfirmDialog(
      context,
      title: _operativo ? 'Marcar no operativo' : 'Marcar operativo',
      message: _operativo
          ? '$etiqueta pasará a "En taller" y no estará disponible para servicios.'
          : '$etiqueta volverá a estar operativo y disponible para servicios.',
      confirmLabel: _operativo ? 'Marcar no operativo' : 'Marcar operativo',
      icon: _operativo ? Icons.car_crash_outlined : Icons.check_circle_outline,
      iconColor: _operativo ? AppColors.warning : AppColors.success,
    );
    if (confirmar != true || !context.mounted) {
      return;
    }
    final bool ok = await cubit.cambiarEstadoVehiculo(_operativo ? VehiculoEstado.reparacion : VehiculoEstado.activo);
    if (!context.mounted) {
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: ok ? 'Vehículo actualizado' : 'Error',
      message: ok ? 'Estado de $etiqueta actualizado.' : cubit.state.error ?? 'No se ha podido cambiar el estado.',
      icon: ok ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: ok ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool guardando = context.select((JmIncidenciaDetalleCubit c) => c.state.guardando);
    final bool baja = vehiculo.estado == VehiculoEstado.baja;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(etiquetaVehiculo(vehiculo), style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
              const SizedBox(height: 4),
              Text(
                estiloEstadoVehiculo(vehiculo.estado).texto,
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ],
          ),
        ),
        if (!baja)
          OutlinedButton(
            onPressed: guardando ? null : () => _cambiar(context),
            child: Text(_operativo ? 'No operativo' : 'Operativo'),
          ),
      ],
    );
  }
}
