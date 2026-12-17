import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../cubit/jm_incidencia_detalle_cubit.dart';
import '../utils/jm_formato.dart';
import 'jm_estado_sheet.dart';

Future<void> _resultado(BuildContext context, {required bool ok, required String titulo, required String mensaje}) {
  return showProfessionalResultDialog(
    context,
    title: ok ? titulo : 'Error',
    message: ok
        ? mensaje
        : context.read<JmIncidenciaDetalleCubit>().state.error ?? 'No se ha podido guardar el cambio.',
    icon: ok ? Icons.check_circle_outline : Icons.error_outline,
    iconColor: ok ? AppColors.success : AppColors.error,
  );
}

/// Botones "Cambiar estado" y "Marcar vehículo no operativo / operativo"
class JmIncidenciaAcciones extends StatelessWidget {
  const JmIncidenciaAcciones({super.key, required this.vehiculo, required this.esPropia});

  final VehiculoEntity? vehiculo;
  final bool esPropia;

  Future<void> _cambiarVehiculo(BuildContext context, VehiculoEntity v) async {
    final bool operativo = v.estado == VehiculoEstado.activo;
    final String etiqueta = etiquetaVehiculo(v);
    final bool? confirmar = await showProfessionalConfirmDialog(
      context,
      title: operativo ? 'Marcar no operativo' : 'Marcar operativo',
      message: operativo
          ? '$etiqueta pasará a "En taller" y no estará disponible para servicios.'
          : '$etiqueta volverá a estar operativo y disponible para servicios.',
      confirmLabel: operativo ? 'Marcar no operativo' : 'Marcar operativo',
      icon: operativo ? Icons.car_crash_outlined : Icons.check_circle_outline,
      iconColor: operativo ? AppColors.warning : AppColors.success,
    );
    if (confirmar != true || !context.mounted) {
      return;
    }
    final bool ok = await context.read<JmIncidenciaDetalleCubit>().cambiarEstadoVehiculo(
      operativo ? VehiculoEstado.reparacion : VehiculoEstado.activo,
    );
    if (context.mounted) {
      await _resultado(context, ok: ok, titulo: 'Vehículo actualizado', mensaje: 'Estado de $etiqueta actualizado.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool guardando = context.select((JmIncidenciaDetalleCubit c) => c.state.guardando);
    final VehiculoEntity? v = vehiculo;
    final bool operativo = v?.estado == VehiculoEstado.activo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton.icon(
          onPressed: guardando ? null : () => mostrarEstadoSheet(context, esPropia: esPropia),
          icon: const Icon(Icons.sync_alt_rounded, size: 20),
          label: const Text('Cambiar estado'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            minimumSize: const Size.fromHeight(48),
            textStyle: JefaturaTexto.labelLg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        if (v != null && v.estado != VehiculoEstado.baja) ...<Widget>[
          const SizedBox(height: 8),
          _BotonAccion(
            icono: operativo ? Icons.no_crash_outlined : Icons.check_circle_outline,
            texto: operativo ? 'Marcar vehículo no operativo' : 'Marcar vehículo operativo',
            color: operativo ? AppColors.emergency : AppColors.success,
            onPressed: guardando ? null : () => _cambiarVehiculo(context, v),
          ),
        ],
      ],
    );
  }
}

/// Botón ancho tintado del color de la acción (rojo "no operativo", verde "operativo")
class _BotonAccion extends StatelessWidget {
  const _BotonAccion({required this.icono, required this.texto, required this.color, required this.onPressed});

  final IconData icono;
  final String texto;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icono, size: 20, color: color),
      label: Text(texto),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: AppColors.onSurface,
        textStyle: JefaturaTexto.labelLg,
        side: BorderSide(color: color.withValues(alpha: 0.4)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

/// Bloque de cierre: solución aplicada + coste → "Guardar cierre" (pasa a Resuelta).
/// Si [esPropia] o [esMecanico], muestra el aviso en lugar del formulario.
class JmCierreCard extends StatefulWidget {
  const JmCierreCard({super.key, required this.incidencia, required this.esPropia, this.esMecanico = false});

  final IncidenciaVehiculoEntity incidencia;
  final bool esPropia;
  final bool esMecanico;

  @override
  State<JmCierreCard> createState() => _JmCierreCardState();
}

class _JmCierreCardState extends State<JmCierreCard> {
  static final NumberFormat _euros = NumberFormat('0.##', 'es');

  late final TextEditingController _solucion = TextEditingController(text: widget.incidencia.solucionAplicada ?? '');
  late final TextEditingController _coste = TextEditingController(
    text: widget.incidencia.costoReparacion == null ? '' : _euros.format(widget.incidencia.costoReparacion),
  );

  @override
  void dispose() {
    _solucion.dispose();
    _coste.dispose();
    super.dispose();
  }

  double? get _costeValor => double.tryParse(_coste.text.trim().replaceAll(',', '.'));
  bool get _costeValido => _coste.text.trim().isEmpty || (_costeValor != null && _costeValor! >= 0);
  bool get _valido => _solucion.text.trim().isNotEmpty && _costeValido;

  Future<void> _guardar() async {
    final EstadoIncidencia actual = widget.incidencia.estado;
    final EstadoIncidencia destino = estadoCierra(actual) ? actual : EstadoIncidencia.resuelta;
    final bool ok = await context.read<JmIncidenciaDetalleCubit>().actualizar(
      destino,
      solucion: _solucion.text,
      coste: _costeValor,
    );
    if (mounted) {
      await _resultado(
        context,
        ok: ok,
        titulo: 'Cierre guardado',
        mensaje: 'La incidencia queda como "${destino.nombre}" con la solución aplicada.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.esMecanico) {
      return const _AvisoCierre(
        'Cuando termines la reparación, finaliza la orden de taller: '
        'el jefe de mantenimiento revisará el trabajo y cerrará la incidencia.',
      );
    }
    if (widget.esPropia) {
      return const _AvisoCierre(
        'Esta incidencia la reportaste tú: no puedes cerrarla. '
        'Debe cerrarla otro jefe de mantenimiento o un administrador.',
      );
    }
    final bool guardando = context.select((JmIncidenciaDetalleCubit c) => c.state.guardando);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _Etiqueta('Solución aplicada'),
        TextField(
          controller: _solucion,
          enabled: !guardando,
          minLines: 2,
          maxLines: 5,
          textInputAction: TextInputAction.newline,
          onChanged: (_) => setState(() {}),
          decoration: _decoracion('Describe la reparación o diagnóstico realizado...'),
        ),
        const SizedBox(height: 12),
        const _Etiqueta('Coste (€)'),
        TextField(
          controller: _coste,
          enabled: !guardando,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          decoration: _decoracion('0,00').copyWith(errorText: _costeValido ? null : 'Importe no válido'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: guardando || !_valido ? null : _guardar,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.success,
            minimumSize: const Size.fromHeight(48),
            textStyle: JefaturaTexto.labelLg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: const Text('Guardar cierre'),
        ),
      ],
    );
  }

  static InputDecoration _decoracion(String pista) => InputDecoration(
    hintText: pista,
    hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
    filled: true,
    fillColor: AppColors.surface,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.outline),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
  );
}

/// Etiqueta encima de un campo (estilo Stitch)
class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(texto, style: JefaturaTexto.labelMd),
    );
  }
}

class _AvisoCierre extends StatelessWidget {
  const _AvisoCierre(this.texto);

  final String texto;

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
            child: Text(texto, style: AppTextStyles.caption.copyWith(color: AppColors.onSurface, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
