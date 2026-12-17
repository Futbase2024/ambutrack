import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../routes/responsable_farmacia_routes.dart';
import '../cubit/rf_solicitudes_cubit.dart';
import '../utils/rf_grupo_solicitud.dart';
import 'rf_preparar_sheet.dart';

/// "Solicitudes recientes" del Inicio: las últimas pendientes con el botón "Preparar reposición"
class RfSolicitudesRecientesSeccion extends StatelessWidget {
  const RfSolicitudesRecientesSeccion({super.key});

  static const int _maximo = 3;

  @override
  Widget build(BuildContext context) {
    final RfSolicitudesState state = context.watch<RfSolicitudesCubit>().state;
    // Las más recientes primero
    final List<RfGrupoSolicitud> grupos = state.grupos(RfPestanaSolicitudes.pendientes).reversed.toList();
    return JefaturaBloque(
      titulo: 'Solicitudes recientes',
      detalle: '${grupos.length} pendiente${grupos.length == 1 ? '' : 's'}',
      child: switch ((state.cargando, grupos.isEmpty)) {
        (true, _) => const LinearProgressIndicator(),
        (_, true) => const JefaturaTodoEnOrden('No hay solicitudes pendientes.'),
        _ => Column(
          children: <Widget>[
            for (final RfGrupoSolicitud g in grupos.take(_maximo))
              Padding(padding: const EdgeInsets.only(bottom: 8), child: _TarjetaReciente(grupo: g)),
            if (grupos.length > _maximo)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.go(rutaSolicitudesFarmacia),
                  child: Text('Ver las ${grupos.length} solicitudes'),
                ),
              ),
          ],
        ),
      },
    );
  }
}

class _TarjetaReciente extends StatelessWidget {
  const _TarjetaReciente({required this.grupo});

  final RfGrupoSolicitud grupo;

  @override
  Widget build(BuildContext context) {
    final bool procesando = context.select((RfSolicitudesCubit c) => c.state.procesando);
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(grupo.vehiculo, style: JefaturaTexto.monoMd.copyWith(color: AppColors.primary)),
                    const SizedBox(height: 2),
                    Text(grupo.solicitante, style: JefaturaTexto.labelMd),
                    const SizedBox(height: 2),
                    Text('${grupo.resumen} · ${antiguedad(grupo.creada)}', style: JefaturaTexto.labelSm),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppBadgeEstado(estilo: AppBadgeEstilo.aviso('Pendiente')),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: procesando ? null : () => mostrarPrepararSheet(context, grupo),
            icon: const Icon(Icons.inventory_rounded, size: 20),
            label: const Text('Preparar reposición'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              textStyle: JefaturaTexto.labelLg,
            ),
          ),
        ],
      ),
    );
  }
}
