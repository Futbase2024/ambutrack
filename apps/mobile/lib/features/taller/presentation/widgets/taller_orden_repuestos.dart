import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../cubit/taller_orden_detalle_cubit.dart';
import '../utils/taller_formato.dart';
import 'taller_campos.dart';
import 'taller_repuesto_sheet.dart';
import 'taller_resultado.dart';

AppBadgeEstilo _estiloRepuesto(EstadoRepuesto e) => switch (e) {
  EstadoRepuesto.solicitado => AppBadgeEstilo.neutro(e.displayName),
  EstadoRepuesto.pedido => AppBadgeEstilo.info(e.displayName),
  EstadoRepuesto.recibido => AppBadgeEstilo.aviso(e.displayName),
  EstadoRepuesto.instalado => AppBadgeEstilo.ok(e.displayName),
};

/// Siguiente paso del repuesto (null si ya está instalado)
EstadoRepuesto? _siguiente(EstadoRepuesto e) => switch (e) {
  EstadoRepuesto.solicitado => EstadoRepuesto.pedido,
  EstadoRepuesto.pedido => EstadoRepuesto.recibido,
  EstadoRepuesto.recibido => EstadoRepuesto.instalado,
  EstadoRepuesto.instalado => null,
};

/// Repuestos de la orden: lista con su estado, avance y alta (si [editable])
class TallerOrdenRepuestos extends StatelessWidget {
  const TallerOrdenRepuestos({super.key, required this.repuestos, required this.editable});

  final List<RepuestoOrdenEntity> repuestos;
  final bool editable;

  Future<void> _anadir(BuildContext context) async {
    final TallerOrdenDetalleCubit cubit = context.read<TallerOrdenDetalleCubit>();
    final NuevoRepuestoOrden? r = await pedirRepuestoOrden(context, catalogo: cubit.catalogo);
    if (r == null || !context.mounted) {
      return;
    }
    final bool ok = await cubit.anadirRepuesto(
      descripcion: r.descripcion,
      cantidad: r.cantidad,
      precio: r.precio,
      repuestoId: r.repuestoId,
      referencia: r.referencia,
    );
    if (!ok && context.mounted) {
      await resultadoTaller(context, ok: false, titulo: '', mensaje: '', error: cubit.state.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double total = repuestos.fold<double>(0, (double s, RepuestoOrdenEntity r) => s + r.importeCalculado);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (repuestos.isEmpty)
          const Text('Sin repuestos.', style: JefaturaTexto.labelSm)
        else ...<Widget>[
          for (final RepuestoOrdenEntity r in repuestos) _FilaRepuesto(repuesto: r, editable: editable),
          const Divider(height: 24),
          Row(
            children: <Widget>[
              const Expanded(child: Text('Total repuestos', style: JefaturaTexto.labelMd)),
              Text(importeTaller(total), style: JefaturaTexto.labelLg),
            ],
          ),
        ],
        if (editable) ...<Widget>[
          const SizedBox(height: 12),
          TallerBotonTintado(
            texto: 'Añadir repuesto',
            icono: Icons.add_shopping_cart_rounded,
            color: AppColors.primary,
            onPressed: () => _anadir(context),
          ),
        ],
      ],
    );
  }
}

class _FilaRepuesto extends StatelessWidget {
  const _FilaRepuesto({required this.repuesto, required this.editable});

  final RepuestoOrdenEntity repuesto;
  final bool editable;

  Future<void> _avanzar(BuildContext context, EstadoRepuesto destino) async {
    final TallerOrdenDetalleCubit cubit = context.read<TallerOrdenDetalleCubit>();
    if (destino == EstadoRepuesto.instalado && repuesto.repuestoId != null) {
      final bool? seguir = await showProfessionalConfirmDialog(
        context,
        title: 'Marcar instalado',
        message: 'Se descontarán ${repuesto.cantidad} del stock del taller.',
        confirmLabel: 'Instalado',
        icon: Icons.build_circle_outlined,
        iconColor: AppColors.success,
      );
      if (seguir != true || !context.mounted) {
        return;
      }
    }
    final bool ok = await cubit.cambiarEstadoRepuesto(repuesto, destino);
    if (!ok && context.mounted) {
      await resultadoTaller(context, ok: false, titulo: '', mensaje: '', error: cubit.state.error);
    }
  }

  Future<void> _quitar(BuildContext context) async {
    final TallerOrdenDetalleCubit cubit = context.read<TallerOrdenDetalleCubit>();
    final bool? seguir = await showProfessionalConfirmDialog(
      context,
      title: 'Quitar repuesto',
      message: '¿Quitar "${repuesto.descripcion}" de la orden?',
      confirmLabel: 'Quitar',
      icon: Icons.delete_outline,
      iconColor: AppColors.error,
    );
    if (seguir == true && context.mounted) {
      final bool ok = await cubit.eliminarRepuesto(repuesto);
      if (!ok && context.mounted) {
        await resultadoTaller(context, ok: false, titulo: '', mensaje: '', error: cubit.state.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final EstadoRepuesto? siguiente = _siguiente(repuesto.estado);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(repuesto.descripcion, style: JefaturaTexto.labelLg),
                Text('${repuesto.cantidad} × ${importeTaller(repuesto.precioUnitario)}', style: JefaturaTexto.labelSm),
              ],
            ),
          ),
          AppBadgeEstado(estilo: _estiloRepuesto(repuesto.estado)),
          if (editable && siguiente != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: AppColors.onSurfaceMuted),
              onSelected: (String v) => v == 'quitar' ? _quitar(context) : _avanzar(context, siguiente),
              itemBuilder: (_) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(value: 'avanzar', child: Text('Marcar ${siguiente.displayName.toLowerCase()}')),
                const PopupMenuItem<String>(value: 'quitar', child: Text('Quitar')),
              ],
            ),
        ],
      ),
    );
  }
}
