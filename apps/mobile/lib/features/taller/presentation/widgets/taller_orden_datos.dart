import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../cubit/taller_orden_detalle_cubit.dart';
import '../utils/taller_formato.dart';
import 'taller_resultado.dart';
import 'taller_selector_mecanico.dart';

/// Datos de la orden: vehículo, taller, prioridad, mecánico, entrada, diagnóstico y avería
class TallerOrdenDatos extends StatelessWidget {
  const TallerOrdenDatos({super.key, required this.orden, required this.esJefe});

  final OrdenReparacionEntity orden;
  final bool esJefe;

  @override
  Widget build(BuildContext context) {
    final String? km = orden.kilometrajeEntrada?.toString();
    return JefaturaBloqueTarjeta(
      titulo: 'Datos de la orden',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          JefaturaFilaDato(etiqueta: 'Vehículo', valor: (orden.vehiculoMatricula ?? '-').toUpperCase()),
          JefaturaFilaDato(etiqueta: 'Origen', valor: orden.origen.displayName),
          JefaturaFilaDato(etiqueta: 'Prioridad', valor: orden.prioridad.displayName),
          JefaturaFilaDato(etiqueta: 'Taller', valor: orden.tallerNombre ?? 'Sin especificar'),
          JefaturaFilaDato(etiqueta: 'Entrada', valor: fechaCorta(orden.fechaEntrada)),
          if (km != null) JefaturaFilaDato(etiqueta: 'Km de entrada', valor: km),
          _FilaMecanico(orden: orden, puedeAsignar: esJefe && orden.estado != EstadoOrdenReparacion.cerrada),
          if ((orden.diagnostico ?? '').trim().isNotEmpty) _Diagnostico(texto: orden.diagnostico!.trim()),
          if (orden.incidenciaId != null) _EnlaceAveria(incidenciaId: orden.incidenciaId!),
        ],
      ),
    );
  }
}

class _FilaMecanico extends StatelessWidget {
  const _FilaMecanico({required this.orden, required this.puedeAsignar});

  final OrdenReparacionEntity orden;
  final bool puedeAsignar;

  Future<void> _asignar(BuildContext context) async {
    final TallerOrdenDetalleCubit cubit = context.read<TallerOrdenDetalleCubit>();
    final MecanicoTallerEntity? m = await elegirMecanicoTaller(
      context,
      cargar: cubit.mecanicos,
      actualId: orden.mecanicoAsignado,
    );
    if (m == null || !context.mounted) {
      return;
    }
    final bool ok = await cubit.asignar(m);
    if (context.mounted) {
      await resultadoTaller(
        context,
        ok: ok,
        titulo: 'Orden asignada',
        mensaje: 'Se ha asignado a ${m.nombre} y se le ha avisado.',
        error: cubit.state.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Mecánico', style: JefaturaTexto.labelMd),
      subtitle: Text(
        orden.mecanicoNombre ?? 'Sin asignar',
        style: JefaturaTexto.labelLg.copyWith(color: orden.mecanicoNombre == null ? AppColors.warning : null),
      ),
      trailing: puedeAsignar
          ? TextButton.icon(
              onPressed: () => _asignar(context),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: Text(orden.mecanicoNombre == null ? 'Asignar' : 'Cambiar'),
            )
          : null,
    );
  }
}

class _Diagnostico extends StatelessWidget {
  const _Diagnostico({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('Diagnóstico', style: JefaturaTexto.labelMd),
          const SizedBox(height: 4),
          Text(texto, style: JefaturaTexto.labelLg.copyWith(fontWeight: FontWeight.w400, height: 1.45)),
        ],
      ),
    );
  }
}

class _EnlaceAveria extends StatelessWidget {
  const _EnlaceAveria({required this.incidenciaId});

  final String incidenciaId;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.car_crash_outlined, color: AppColors.primary),
      title: Text('Ver la avería', style: JefaturaTexto.labelLg.copyWith(color: AppColors.primary)),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
      onTap: () => context.push(rutaAveriaTaller(incidenciaId, rolesTaller(context))),
    );
  }
}
