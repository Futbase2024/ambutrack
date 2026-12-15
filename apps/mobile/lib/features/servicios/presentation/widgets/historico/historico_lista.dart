import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../card/servicio_estado_badge.dart';
import '../traslado_formato.dart';
import 'historico_filtro.dart';

/// Lista del histórico: resumen del periodo y servicios agrupados por día
class HistoricoLista extends StatelessWidget {
  const HistoricoLista({
    super.key,
    required this.traslados,
    required this.conIncidencia,
    required this.tituloResumen,
  });

  /// Ya filtrados y ordenados (día reciente primero, hora ascendente)
  final List<TrasladoEntity> traslados;
  final Set<String> conIncidencia;
  final String tituloResumen;

  @override
  Widget build(BuildContext context) {
    final List<HistoricoGrupoDia> grupos = HistoricoFiltro.agruparPorDia(traslados);
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      itemCount: grupos.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (BuildContext context, int i) => i == 0
          ? _Resumen(titulo: tituloResumen, total: traslados.length)
          : _GrupoDia(grupo: grupos[i - 1], conIncidencia: conIncidencia),
    );
  }
}

/// "Total servicios en diciembre · 42 servicios"
class _Resumen extends StatelessWidget {
  const _Resumen({required this.titulo, required this.total});

  final String titulo;
  final int total;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      radio: 16,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(titulo, style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurfaceMuted)),
                const SizedBox(height: 2),
                Text(
                  '$total ${total == 1 ? 'servicio' : 'servicios'}',
                  style: AppTextStyles.headline.copyWith(fontSize: 24, color: AppColors.primary, letterSpacing: -0.3),
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.analytics_outlined, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

/// Título del día y tarjeta con sus servicios separados por líneas
class _GrupoDia extends StatelessWidget {
  const _GrupoDia({required this.grupo, required this.conIncidencia});

  final HistoricoGrupoDia grupo;
  final Set<String> conIncidencia;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            HistoricoFiltro.tituloDia(grupo.dia, grupo.traslados.length),
            style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
          ),
        ),
        const SizedBox(height: 8),
        AppTarjeta(
          radio: 16,
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              for (int i = 0; i < grupo.traslados.length; i++) ...<Widget>[
                if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.outline),
                _FilaServicio(
                  traslado: grupo.traslados[i],
                  conIncidencia: conIncidencia.contains(grupo.traslados[i].id),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Fila: hora, paciente y estado; debajo origen → destino. Abre el detalle.
class _FilaServicio extends StatelessWidget {
  const _FilaServicio({required this.traslado, required this.conIncidencia});

  final TrasladoEntity traslado;
  final bool conIncidencia;

  String get _ruta {
    final String origen = traslado.origenCompleto ?? '—';
    final String destino = traslado.destinoCompleto ?? '—';
    return '$origen → $destino';
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle fuerte = AppTextStyles.subtitle.copyWith(color: AppColors.onSurface);
    return InkWell(
      onTap: () => context.push('/servicios/${traslado.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(TrasladoFormato.hora(traslado), style: fuerte.copyWith(fontFeatures: _tabular)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    (traslado.pacienteNombre ?? 'Paciente').toUpperCase(),
                    style: fuerte,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                if (conIncidencia)
                  const _BadgeIncidencia()
                else
                  ServicioEstadoBadge(estado: EstadoTraslado.fromValue(traslado.estado)),
              ],
            ),
            const SizedBox(height: 6),
            Text(_ruta, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted)),
          ],
        ),
      ),
    );
  }

  static const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];
}

/// Badge ámbar con punto: el servicio tuvo una incidencia
class _BadgeIncidencia extends StatelessWidget {
  const _BadgeIncidencia();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: AppColors.warning, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text('Con incidencia', style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurface)),
        ],
      ),
    );
  }
}
