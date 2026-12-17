import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/jm_incidencias_cubit.dart';
import '../utils/jm_formato.dart';
import '../utils/jm_resumen_flota.dart';

/// Tarjeta Stitch de una incidencia: vehículo, quién y cuándo, badge, descripción, fotos y "Ver detalle"
class JmIncidenciaCard extends StatelessWidget {
  const JmIncidenciaCard({super.key, required this.item, required this.onTap});

  final JmIncidenciaConVehiculo item;
  final VoidCallback onTap;

  /// Borde rojo en las abiertas de prioridad alta/crítica, ámbar en las de taller
  static Color? _borde(IncidenciaVehiculoEntity i) {
    if (i.estado == EstadoIncidencia.enReparacion) {
      return AppColors.warning.withValues(alpha: 0.4);
    }
    final bool urgente = i.prioridad == PrioridadIncidencia.alta || i.prioridad == PrioridadIncidencia.critica;
    return incidenciaAbierta(i) && urgente ? AppColors.error.withValues(alpha: 0.4) : null;
  }

  /// Prioridad mientras está abierta; después, el estado ("En taller", "Resuelta")
  static AppBadgeEstilo _badge(IncidenciaVehiculoEntity i) {
    if (i.estado == EstadoIncidencia.enReparacion) {
      return AppBadgeEstilo.aviso('En taller');
    }
    return incidenciaAbierta(i) ? estiloPrioridad(i.prioridad) : estiloEstadoIncidencia(i.estado);
  }

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity i = item.incidencia;
    final String descripcion = i.descripcion.trim().isEmpty ? i.titulo : i.descripcion.trim();
    final List<String> fotos = i.fotosUrls ?? const <String>[];
    return AppTarjeta(
      onTap: onTap,
      colorBorde: _borde(i),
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
                    Text(item.vehiculo, style: JefaturaTexto.monoMd),
                    const SizedBox(height: 2),
                    Text(
                      '${i.reportadoPorNombre.toUpperCase()} · ${fechaCorta(i.fechaReporte)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: JefaturaTexto.labelSm,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppBadgeEstado(estilo: _badge(i)),
            ],
          ),
          const SizedBox(height: 12),
          if (i.titulo.trim().isNotEmpty && i.titulo.trim() != descripcion) ...<Widget>[
            Text(i.titulo.trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: JefaturaTexto.labelLg),
            const SizedBox(height: 4),
          ],
          Text(
            descripcion,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: JefaturaTexto.labelMd.copyWith(fontSize: 15, height: 1.45),
          ),
          if (fotos.isNotEmpty) ...<Widget>[const SizedBox(height: 12), _Miniaturas(rutas: fotos)],
          if (incidenciaAbierta(i)) ...<Widget>[
            const SizedBox(height: 12),
            JefaturaBotonSecundario(texto: 'Ver detalle', onPressed: onTap),
          ],
        ],
      ),
    );
  }
}

/// Hasta 3 miniaturas de 64×48 (con "+N" si hay más)
class _Miniaturas extends StatelessWidget {
  const _Miniaturas({required this.rutas});

  final List<String> rutas;

  static const int _maximo = 3;

  @override
  Widget build(BuildContext context) {
    final JmIncidenciasCubit cubit = context.read<JmIncidenciasCubit>();
    final int resto = rutas.length - _maximo;
    return Row(
      children: <Widget>[
        for (final String ruta in rutas.take(_maximo)) ...<Widget>[
          _Miniatura(url: cubit.urlFoto(ruta)),
          const SizedBox(width: 8),
        ],
        if (resto > 0) Text('+$resto', style: JefaturaTexto.labelMd.copyWith(color: AppColors.onSurfaceMuted)),
      ],
    );
  }
}

class _Miniatura extends StatelessWidget {
  const _Miniatura({required this.url});

  final Future<String?> url;

  @override
  Widget build(BuildContext context) {
    const Widget hueco = ColoredBox(
      color: AppColors.surfaceSubtle,
      child: Center(child: Icon(Icons.photo_outlined, size: 18, color: AppColors.onSurfaceMuted)),
    );
    return Container(
      width: 64,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: FutureBuilder<String?>(
        future: url,
        builder: (BuildContext context, AsyncSnapshot<String?> s) {
          final String? u = s.data;
          if (u == null) {
            return hueco;
          }
          return Image.network(u, fit: BoxFit.cover, errorBuilder: (_, _, _) => hueco);
        },
      ),
    );
  }
}
