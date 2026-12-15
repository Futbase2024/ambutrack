import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../servicios/presentation/widgets/traslado_formato.dart';
import '../../routes/jt_rutas.dart';
import '../utils/jt_formato.dart';

/// Paciente, horario, ruta y necesidades del traslado
class JtDatosTraslado extends StatelessWidget {
  const JtDatosTraslado({super.key, required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final String? obs = t.observaciones;
    return JefaturaSeccion(
      titulo: pacienteTraslado(t),
      icono: Icons.personal_injury_outlined,
      accion: AppBadgeEstado(estilo: estiloEstadoTraslado(t)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          JefaturaDato(etiqueta: 'Fecha y hora', valor: TrasladoFormato.fechaYHora(t)),
          JefaturaDato(etiqueta: 'Tipo', valor: tipoTrasladoTexto(t)),
          if (t.codigo != null) JefaturaDato(etiqueta: 'Código', valor: t.codigo!),
          JefaturaDato(etiqueta: 'Origen', valor: lugarTraslado(t.origen, t.tipoOrigen)),
          JefaturaDato(etiqueta: 'Destino', valor: lugarTraslado(t.destino, t.tipoDestino)),
          if (t.motivoTraslado != null) JefaturaDato(etiqueta: 'Motivo', valor: t.motivoTraslado!.nombre),
          JefaturaDato(etiqueta: 'Movilidad', valor: movilidadTraslado(t)),
          if (obs != null && obs.trim().isNotEmpty) JefaturaDato(etiqueta: 'Observaciones', valor: obs.trim()),
        ],
      ),
    );
  }
}

/// Incidencias de servicio reportadas en este traslado
class JtIncidenciasTraslado extends StatelessWidget {
  const JtIncidenciasTraslado({super.key, required this.incidencias});

  final List<IncidenciaTrasladoEntity> incidencias;

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: 'Incidencias',
      icono: Icons.report_gmailerrorred_rounded,
      color: AppColors.error,
      child: Column(
        children: <Widget>[
          for (final IncidenciaTrasladoEntity i in incidencias)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: i.pendiente ? () => context.go(JtRutas.incidencias) : null,
              title: Text(i.mensaje),
              subtitle: Text(
                '${i.reportadoPorNombre.toUpperCase()} · ${fechaHoraCorta(i.fechaReporte)}'
                '${i.resolucion == null ? '' : ' · ${i.resolucion!.label}'}',
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
              trailing: AppBadgeEstado(estilo: estiloIncidenciaServicio(i)),
            ),
        ],
      ),
    );
  }
}

/// Cronología de estados (más reciente arriba)
class JtHistorialEstados extends StatelessWidget {
  const JtHistorialEstados({super.key, required this.historial});

  final List<HistorialEstadoEntity> historial;

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: 'Historial de estados',
      icono: Icons.timeline_rounded,
      child: historial.isEmpty
          ? const JefaturaVacio('Todavía no hay cambios de estado.')
          : Column(children: <Widget>[for (final HistorialEstadoEntity h in historial) _FilaHistorial(cambio: h)]),
    );
  }
}

class _FilaHistorial extends StatelessWidget {
  const _FilaHistorial({required this.cambio});

  final HistorialEstadoEntity cambio;

  @override
  Widget build(BuildContext context) {
    final String estado = EstadoTraslado.fromValue(cambio.estadoNuevo)?.label ?? cambio.estadoNuevo;
    final String? quien = cambio.usuarioNombre;
    final String? obs = cambio.observaciones;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Icon(Icons.circle, size: 10, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  estado,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
                Text(
                  <String>[
                    fechaHoraCorta(cambio.fechaCambio),
                    if (quien != null && quien.isNotEmpty) quien.toUpperCase(),
                  ].join(' · '),
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                ),
                if (obs != null && obs.trim().isNotEmpty)
                  Text(obs.trim(), style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "11/12 08:30" en hora local
String fechaHoraCorta(DateTime f) => DateFormat('dd/MM HH:mm').format(f.toLocal());
