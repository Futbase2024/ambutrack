import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../cubit/taller_orden_detalle_cubit.dart';
import '../utils/taller_formato.dart';
import '../widgets/taller_historial_orden.dart';
import '../widgets/taller_orden_acciones.dart';
import '../widgets/taller_orden_datos.dart';
import '../widgets/taller_orden_repuestos.dart';
import '../widgets/taller_orden_trabajo.dart';

/// Ficha a pantalla completa de una orden de reparación (jefe de mantenimiento y mecánico)
class TallerOrdenDetallePage extends StatelessWidget {
  const TallerOrdenDetallePage({super.key, required this.ordenId});

  final String ordenId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TallerOrdenDetalleCubit>(
      create: (_) => getIt<TallerOrdenDetalleCubit>()..cargar(ordenId),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: BlocBuilder<TallerOrdenDetalleCubit, TallerOrdenDetalleState>(
          builder: (BuildContext context, TallerOrdenDetalleState state) {
            final OrdenReparacionEntity? o = state.orden;
            return Column(
              children: <Widget>[
                AppCabecera(
                  titulo: o == null || o.numeroOrden.isEmpty ? 'Orden de reparación' : o.numeroOrden,
                  subtitulo: o?.vehiculoMatricula?.toUpperCase(),
                  acciones: <Widget>[
                    if (o != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: AppBadgeEstado(estilo: estiloEstadoOrden(o.estado)),
                      ),
                  ],
                ),
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: JefaturaCargaView(
                      carga: state.carga,
                      error: state.error,
                      onReintentar: () => context.read<TallerOrdenDetalleCubit>().cargar(ordenId),
                      child: _Contenido(state: state),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state});

  final TallerOrdenDetalleState state;

  @override
  Widget build(BuildContext context) {
    final OrdenReparacionEntity? o = state.orden;
    if (o == null) {
      return const SizedBox.shrink();
    }
    final bool esJefe = esJefeTaller(rolesTaller(context));
    final bool editable = o.estado != EstadoOrdenReparacion.cerrada && o.estado != EstadoOrdenReparacion.anulada;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<TallerOrdenDetalleCubit>().cargar(o.id),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          TallerOrdenAcciones(orden: o, esJefe: esJefe),
          const SizedBox(height: 16),
          TallerOrdenDatos(orden: o, esJefe: esJefe),
          const SizedBox(height: 16),
          if (editable)
            JefaturaBloqueTarjeta(
              titulo: 'Trabajo',
              child: TallerOrdenTrabajo(key: ValueKey<Object?>(o.updatedAt), orden: o),
            )
          else
            JefaturaBloqueTarjeta(
              titulo: 'Trabajo',
              child: _TrabajoLectura(orden: o),
            ),
          const SizedBox(height: 16),
          JefaturaBloqueTarjeta(
            titulo: 'Repuestos',
            child: TallerOrdenRepuestos(repuestos: state.repuestos, editable: editable),
          ),
          const SizedBox(height: 16),
          JefaturaBloqueTarjeta(
            titulo: 'Costes',
            child: _Costes(orden: o),
          ),
          const SizedBox(height: 16),
          JefaturaBloqueTarjeta(
            titulo: 'Historial',
            child: TallerHistorialOrden(historial: state.historial),
          ),
        ],
      ),
    );
  }
}

class _TrabajoLectura extends StatelessWidget {
  const _TrabajoLectura({required this.orden});

  final OrdenReparacionEntity orden;

  @override
  Widget build(BuildContext context) {
    final String trabajos = (orden.trabajosRealizados ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(trabajos.isEmpty ? 'Sin trabajo registrado.' : trabajos, style: JefaturaTexto.labelMd),
        if (orden.manoObraHoras > 0)
          JefaturaFilaDato(etiqueta: 'Horas', valor: orden.manoObraHoras.toString().replaceAll('.', ',')),
        if (orden.kilometrajeSalida != null)
          JefaturaFilaDato(etiqueta: 'Km de salida', valor: orden.kilometrajeSalida.toString()),
      ],
    );
  }
}

class _Costes extends StatelessWidget {
  const _Costes({required this.orden});

  final OrdenReparacionEntity orden;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        JefaturaFilaDato(etiqueta: 'Mano de obra', valor: importeTaller(orden.costoManoObra)),
        JefaturaFilaDato(etiqueta: 'Repuestos', valor: importeTaller(orden.costoRepuestos)),
        if (orden.costoGrua > 0) JefaturaFilaDato(etiqueta: 'Grúa', valor: importeTaller(orden.costoGrua)),
        const Divider(height: 16),
        JefaturaFilaDato(etiqueta: 'Total', valor: importeTaller(orden.costoTotal), estiloValor: JefaturaTexto.labelLg),
      ],
    );
  }
}
