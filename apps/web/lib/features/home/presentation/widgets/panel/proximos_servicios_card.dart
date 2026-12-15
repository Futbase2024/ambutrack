import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/widgets/common/traslado_gestion_helpers.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Por debajo de este ancho se ocultan las columnas Origen → Destino y Tipo
const double _kAnchoCompleto = 760;

/// Ruta donde se gestionan los traslados del día
const String _kRutaPlanificar = '/servicios/planificar';

/// Tabla de traslados sin cerrar con salida en la próxima hora
class ProximosServiciosCard extends StatelessWidget {
  const ProximosServiciosCard({required this.traslados, required this.ahora, super.key});

  final List<TrasladoEntity> traslados;
  final DateTime ahora;

  String get _subtitulo {
    final String desde = TrasladoGestion.hora(ahora);
    final String hasta = TrasladoGestion.hora(ahora.add(const Duration(hours: 1)));
    final int n = traslados.length;
    return 'Salidas programadas entre $desde y $hasta · $n ${n == 1 ? 'traslado' : 'traslados'}';
  }

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(24),
            child: PanelCardHeader(
              title: 'Próximos servicios (siguiente hora)',
              subtitle: _subtitulo,
              trailing: PanelLink(
                label: 'Ver tráfico completo',
                arrow: true,
                onTap: () => context.go(_kRutaPlanificar),
              ),
            ),
          ),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              final bool completo = c.maxWidth >= _kAnchoCompleto;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Cabecera(completo: completo),
                  if (traslados.isEmpty)
                    const _SinServicios()
                  else
                    for (final TrasladoEntity t in traslados) _Fila(traslado: t, completo: completo),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Anchos de columna compartidos por cabecera y filas
class _Col {
  static const double hora = 72;
  static const double codigo = 130;
  static const double tipo = 140;
  static const double estado = 150;
  static const double acciones = 56;
  static const int pacienteFlex = 3;
  static const int rutaFlex = 3;
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.completo});

  final bool completo;

  @override
  Widget build(BuildContext context) {
    final TextStyle s = AppTypography.tableHeader;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.surfaceSubtle,
        border: Border(top: BorderSide(color: AppColors.outline), bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(width: _Col.hora, child: Text('HORA', style: s)),
          SizedBox(width: _Col.codigo, child: Text('CÓDIGO / UNIDAD', style: s)),
          Expanded(flex: _Col.pacienteFlex, child: Text('PACIENTE', style: s)),
          if (completo) ...<Widget>[
            Expanded(flex: _Col.rutaFlex, child: Text('ORIGEN → DESTINO', style: s)),
            SizedBox(width: _Col.tipo, child: Text('TIPO', style: s)),
          ],
          SizedBox(width: _Col.estado, child: Text('ESTADO', style: s)),
          SizedBox(width: _Col.acciones, child: Text('', style: s)),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.traslado, required this.completo});

  final TrasladoEntity traslado;
  final bool completo;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final TextStyle muted = AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted);
    return InkWell(
      onTap: () => context.go(_kRutaPlanificar),
      hoverColor: AppColors.surfacePage,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: _Col.hora,
              child: Text(
                TrasladoGestion.hora(t.horaProgramada),
                style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            SizedBox(
              width: _Col.codigo,
              child: _DosLineas(
                arriba: Text(t.codigo ?? '—', style: AppTypography.monoCode),
                abajo: Text(t.matriculaVehiculo ?? 'Sin asignar', style: AppTypography.monoSm),
              ),
            ),
            Expanded(
              flex: _Col.pacienteFlex,
              child: _DosLineas(
                arriba: Text(
                  TrasladoGestion.paciente(t),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w500),
                ),
                abajo: Text(t.paciente?.documento ?? '', style: AppTypography.monoSm),
              ),
            ),
            if (completo) ...<Widget>[
              Expanded(
                flex: _Col.rutaFlex,
                child: _DosLineas(
                  arriba: Text(
                    TrasladoGestion.origen(t),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.tableCell,
                  ),
                  abajo: Text(TrasladoGestion.destino(t), maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                ),
              ),
              SizedBox(
                width: _Col.tipo,
                child: Text(
                  t.motivoTraslado?.nombre ?? TrasladoGestion.tipo(t),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tableCell,
                ),
              ),
            ],
            SizedBox(width: _Col.estado, child: _EstadoPill(traslado: t)),
            SizedBox(
              width: _Col.acciones,
              child: Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Ver en planificación',
                  iconSize: 18,
                  color: AppColors.info,
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: () => context.go(_kRutaPlanificar),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DosLineas extends StatelessWidget {
  const _DosLineas({required this.arriba, required this.abajo});

  final Widget arriba;
  final Widget abajo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[arriba, abajo]),
    );
  }
}

/// Estado del traslado como badge en píldora con punto
class _EstadoPill extends StatelessWidget {
  const _EstadoPill({required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final String? e = traslado.estado;
    if (e == 'pendiente' && traslado.idVehiculo == null) {
      return const PanelPill(
        text: 'Pendiente unidad',
        color: AppColors.warning,
        background: AppColors.warningSoft,
        dot: true,
      );
    }
    final String label = TrasladoGestion.estadoLabel(e);
    if (TrasladoGestion.estadosEnRuta.contains(e)) {
      return PanelPill(text: label, color: AppColors.info, background: AppColors.infoSoft, dot: true);
    }
    if (e == 'asignado' || e == 'enviado') {
      return PanelPill(
        text: label,
        color: AppColors.success,
        background: AppColors.successSoft,
        dot: true,
      );
    }
    return PanelPill(
      text: label,
      color: AppColors.inactive,
      background: AppColors.surfacePage,
      dot: true,
      bordered: true,
    );
  }
}

class _SinServicios extends StatelessWidget {
  const _SinServicios();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        children: <Widget>[
          const Icon(Icons.event_available_outlined, size: 32, color: AppColors.disabled),
          const SizedBox(height: 8),
          Text(
            'No hay salidas programadas en la próxima hora',
            style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}
