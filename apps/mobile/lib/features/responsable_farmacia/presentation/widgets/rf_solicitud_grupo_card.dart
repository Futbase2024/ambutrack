import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/rf_solicitudes_cubit.dart';
import '../utils/rf_formato.dart';
import '../utils/rf_grupo_solicitud.dart';
import 'rf_preparar_sheet.dart';
import 'rf_solicitud_acciones.dart';

/// Tarjeta de un grupo de solicitudes; el contenido y las acciones dependen de la pestaña
class RfSolicitudGrupoCard extends StatelessWidget {
  const RfSolicitudGrupoCard({super.key, required this.grupo, required this.pestana});

  final RfGrupoSolicitud grupo;
  final RfPestanaSolicitudes pestana;

  @override
  Widget build(BuildContext context) {
    final RfSolicitudesState state = context.watch<RfSolicitudesCubit>().state;
    final String? obs = grupo.observaciones;
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Cabecera(grupo: grupo, pestana: pestana, badge: _badge(state)),
          const SizedBox(height: 12),
          if (pestana == RfPestanaSolicitudes.pendientes)
            RfLineasSolicitud(grupo: grupo)
          else
            Text(_detalle(), style: JefaturaTexto.labelMd.copyWith(color: AppColors.onSurfaceMuted, fontSize: 15)),
          if (obs != null && pestana != RfPestanaSolicitudes.entregadas) ...<Widget>[
            const SizedBox(height: 8),
            Text('"$obs"', style: JefaturaTexto.labelSm.copyWith(fontStyle: FontStyle.italic)),
          ],
          if (pestana != RfPestanaSolicitudes.entregadas) ...<Widget>[
            const SizedBox(height: 12),
            _Acciones(grupo: grupo, pestana: pestana, procesando: state.procesando),
          ],
        ],
      ),
    );
  }

  AppBadgeEstilo _badge(RfSolicitudesState state) => switch (pestana) {
    RfPestanaSolicitudes.pendientes => rfEstiloDisponibilidad(state.disponibilidad(grupo)),
    RfPestanaSolicitudes.preparadas => AppBadgeEstilo.info('Preparada'),
    RfPestanaSolicitudes.entregadas => AppBadgeEstilo.ok('Entregada'),
  };

  String _detalle() {
    if (pestana == RfPestanaSolicitudes.preparadas) {
      final DateTime? p = grupo.primera.preparadaAt;
      return 'Caja lista${p == null ? '' : ' (${rfCuando(p).toLowerCase()})'} · ${grupo.resumen}.';
    }
    final DateTime? r = grupo.resuelta;
    final String? nota = grupo.lineas
        .map((SolicitudReposicionEntity s) => s.notaResolucion)
        .whereType<String>()
        .firstOrNull;
    final String cuando = r == null ? 'Entregado' : 'Entregado ${rfCuando(r).toLowerCase().replaceFirst(',', '')}';
    return nota == null ? '$cuando · ${grupo.resumen}.' : '$cuando · $nota.';
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.grupo, required this.pestana, required this.badge});

  final RfGrupoSolicitud grupo;
  final RfPestanaSolicitudes pestana;
  final AppBadgeEstilo badge;

  @override
  Widget build(BuildContext context) {
    final Set<CausaReposicion> causas = grupo.lineas.map((SolicitudReposicionEntity s) => s.causa).toSet();
    final bool entregada = pestana == RfPestanaSolicitudes.entregadas;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                grupo.vehiculo,
                style: JefaturaTexto.monoMd.copyWith(color: entregada ? AppColors.onSurface : AppColors.primary),
              ),
              const SizedBox(height: 2),
              Text(grupo.solicitante, style: JefaturaTexto.labelLg),
              if (!entregada) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  '${rfCuando(grupo.creada)}${causas.length == 1 ? ' · ${causas.first.nombre}' : ''}',
                  style: JefaturaTexto.labelSm,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        AppBadgeEstado(estilo: badge),
      ],
    );
  }
}

/// Productos pedidos con sus unidades, en una caja gris
class RfLineasSolicitud extends StatelessWidget {
  const RfLineasSolicitud({super.key, required this.grupo});

  final RfGrupoSolicitud grupo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(10)),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < grupo.lineas.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(grupo.lineas[i].productoNombre ?? 'Material', style: JefaturaTexto.labelMd)),
                  const SizedBox(width: 8),
                  Text(rfUds(grupo.lineas[i].cantidad), style: JefaturaTexto.labelMd),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Rechazar + Preparar (pendientes) · Rechazar + Confirmar entrega (preparadas)
class _Acciones extends StatelessWidget {
  const _Acciones({required this.grupo, required this.pestana, required this.procesando});

  final RfGrupoSolicitud grupo;
  final RfPestanaSolicitudes pestana;
  final bool procesando;

  @override
  Widget build(BuildContext context) {
    final bool preparada = pestana == RfPestanaSolicitudes.preparadas;
    return Row(
      children: <Widget>[
        Expanded(
          child: JefaturaBotonSecundario(
            texto: 'Rechazar',
            onPressed: procesando ? null : () => rechazarGrupoSolicitud(context, grupo),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton(
            onPressed: procesando
                ? null
                : () => preparada ? entregarGrupoSolicitud(context, grupo) : mostrarPrepararSheet(context, grupo),
            style: FilledButton.styleFrom(
              backgroundColor: preparada ? AppColors.success : AppColors.primary,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              textStyle: JefaturaTexto.labelLg,
            ),
            child: Text(preparada ? 'Entregar' : 'Preparar'),
          ),
        ),
      ],
    );
  }
}
