import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/taller_orden_detalle_cubit.dart';
import '../utils/taller_formato.dart';
import 'taller_campos.dart';
import 'taller_resultado.dart';

Color _colorDestino(EstadoOrdenReparacion e) => switch (e) {
  EstadoOrdenReparacion.finalizada || EstadoOrdenReparacion.cerrada => AppColors.success,
  EstadoOrdenReparacion.esperandoRepuestos => AppColors.warning,
  EstadoOrdenReparacion.anulada => AppColors.error,
  _ => AppColors.primary,
};

/// Botones con los cambios de estado permitidos (los del jefe solo si [esJefe])
class TallerOrdenAcciones extends StatelessWidget {
  const TallerOrdenAcciones({super.key, required this.orden, required this.esJefe});

  final OrdenReparacionEntity orden;
  final bool esJefe;

  /// Pregunta antes de las acciones con consecuencias. true = seguir
  Future<bool> _confirmar(BuildContext context, EstadoOrdenReparacion destino) async {
    final String? mensaje = switch (destino) {
      EstadoOrdenReparacion.finalizada =>
        'Se avisará al jefe de mantenimiento para que confirme la reparación. Revisa antes el trabajo realizado.',
      EstadoOrdenReparacion.anulada => 'La orden quedará anulada y no contará en los costes.',
      EstadoOrdenReparacion.cerrada => 'La orden quedará cerrada y ya no se podrá modificar.',
      EstadoOrdenReparacion.enProceso when orden.estado == EstadoOrdenReparacion.finalizada =>
        'La orden vuelve a "En proceso" y se avisará al mecánico.',
      _ => null,
    };
    if (mensaje == null) {
      return true;
    }
    final bool? ok = await showProfessionalConfirmDialog(
      context,
      title: accionEstadoOrden(orden.estado, destino),
      message: mensaje,
      confirmLabel: 'Confirmar',
      icon: iconoEstadoOrden(destino),
      iconColor: _colorDestino(destino),
    );
    return ok == true;
  }

  Future<void> _cambiar(BuildContext context, EstadoOrdenReparacion destino) async {
    if (destino == EstadoOrdenReparacion.finalizada && (orden.trabajosRealizados ?? '').trim().isEmpty) {
      await showProfessionalResultDialog(
        context,
        title: 'Falta el trabajo realizado',
        message: 'Describe y guarda el trabajo realizado antes de finalizar la orden.',
        icon: Icons.edit_note_rounded,
        iconColor: AppColors.warning,
      );
      return;
    }
    if (!await _confirmar(context, destino) || !context.mounted) {
      return;
    }
    final TallerOrdenDetalleCubit cubit = context.read<TallerOrdenDetalleCubit>();
    final bool ok = await cubit.cambiarEstado(destino);
    if (context.mounted) {
      await resultadoTaller(
        context,
        ok: ok,
        titulo: 'Estado actualizado',
        mensaje: 'La orden ha pasado a "${destino.displayName}".',
        error: cubit.state.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool guardando = context.select((TallerOrdenDetalleCubit c) => c.state.guardando);
    final List<EstadoOrdenReparacion> destinos = orden.estado.siguientesPara(esJefe: esJefe);
    final bool pendienteConfirmar =
        esJefe && orden.estado == EstadoOrdenReparacion.finalizada && orden.incidenciaId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (pendienteConfirmar) ...<Widget>[_ConfirmarAveria(orden: orden), const SizedBox(height: 12)],
        if (destinos.isEmpty) Text(_sinAcciones, style: JefaturaTexto.labelSm, textAlign: TextAlign.center),
        for (int i = 0; i < destinos.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 8),
          if (i == 0 && destinos[i] != EstadoOrdenReparacion.anulada)
            TallerBotonPrincipal(
              texto: accionEstadoOrden(orden.estado, destinos[i]),
              icono: iconoEstadoOrden(destinos[i]),
              color: _colorDestino(destinos[i]),
              onPressed: guardando ? null : () => _cambiar(context, destinos[i]),
            )
          else
            TallerBotonTintado(
              texto: accionEstadoOrden(orden.estado, destinos[i]),
              icono: iconoEstadoOrden(destinos[i]),
              color: _colorDestino(destinos[i]),
              onPressed: guardando ? null : () => _cambiar(context, destinos[i]),
            ),
        ],
      ],
    );
  }

  String get _sinAcciones => switch (orden.estado) {
    EstadoOrdenReparacion.cerrada => 'Orden cerrada.',
    EstadoOrdenReparacion.finalizada => 'Orden finalizada: pendiente de que el jefe de mantenimiento la confirme.',
    EstadoOrdenReparacion.anulada => 'Orden anulada.',
    _ => '',
  };
}

/// Aviso para el jefe: la orden está finalizada y falta dar la avería por resuelta
class _ConfirmarAveria extends StatelessWidget {
  const _ConfirmarAveria({required this.orden});

  final OrdenReparacionEntity orden;

  Future<void> _abrir(BuildContext context) async {
    final TallerOrdenDetalleCubit cubit = context.read<TallerOrdenDetalleCubit>();
    await context.push<void>(rutaAveriaTaller(orden.incidenciaId!, rolesTaller(context)));
    await cubit.cargar(orden.id);
  }

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      colorBorde: AppColors.success.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(Icons.fact_check_outlined, color: AppColors.success),
              SizedBox(width: 8),
              Expanded(child: Text('Reparación terminada', style: JefaturaTexto.labelLg)),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Revisa el trabajo y da la avería por resuelta. Al hacerlo, esta orden se cerrará sola.',
            style: JefaturaTexto.labelSm,
          ),
          const SizedBox(height: 12),
          TallerBotonPrincipal(
            texto: 'Confirmar avería',
            icono: Icons.task_alt_rounded,
            color: AppColors.success,
            onPressed: () => _abrir(context),
          ),
        ],
      ),
    );
  }
}
