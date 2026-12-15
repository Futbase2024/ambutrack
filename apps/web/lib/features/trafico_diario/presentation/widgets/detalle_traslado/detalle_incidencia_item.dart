import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_incidencia_acciones.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_ediciones_conductor.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_servicio_formato.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Una incidencia: motivo, nota, estado, respuestas de coordinación y acciones
class DetalleIncidenciaItem extends StatelessWidget {
  const DetalleIncidenciaItem({required this.incidencia, required this.callbacks, super.key});

  final IncidenciaTrasladoEntity incidencia;
  final DetalleIncidenciaCallbacks callbacks;

  @override
  Widget build(BuildContext context) {
    final String? nota = incidencia.notaConductor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                incidencia.mensaje,
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray900),
              ),
            ),
            _EstadoBadge(incidencia: incidencia),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${IncidenciaServicioFormato.fechaHora(incidencia.fechaReporte.toLocal())} · '
          '${incidencia.reportadoPorNombre.toUpperCase()}'
          '${incidencia.registradaPorCoordinacion ? ' · REGISTRADA POR COORDINACIÓN' : ''}',
          style: GoogleFonts.inter(fontSize: 11, color: AppColors.gray600),
        ),
        if (nota != null && nota.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '"$nota"',
              style: GoogleFonts.inter(fontSize: 11, fontStyle: FontStyle.italic, color: AppColors.gray700),
            ),
          ),
        IncidenciaEdicionesConductor(actualizaciones: incidencia.actualizaciones, fontSize: 11),
        for (final RespuestaIncidenciaTraslado r in incidencia.respuestas) _RespuestaItem(respuesta: r),
        DetalleIncidenciaAcciones(incidencia: incidencia, callbacks: callbacks),
      ],
    );
  }
}

/// Badge del estado (o la resolución final si está resuelta)
class _EstadoBadge extends StatelessWidget {
  const _EstadoBadge({required this.incidencia});

  final IncidenciaTrasladoEntity incidencia;

  @override
  Widget build(BuildContext context) {
    final ResolucionIncidenciaTraslado? resolucion = incidencia.resolucion;
    final bool resuelta = !incidencia.pendiente && resolucion != null;
    final Color color = resuelta
        ? IncidenciaServicioFormato.color(resolucion)
        : IncidenciaServicioFormato.colorEstado(incidencia.estado);
    final String texto = resuelta ? resolucion.label : incidencia.estado.label;
    return Align(
      alignment: Alignment.centerRight,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            texto.toUpperCase(),
            style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ),
    );
  }
}

/// Respuesta/decisión de coordinación dentro del historial
class _RespuestaItem extends StatelessWidget {
  const _RespuestaItem({required this.respuesta});

  final RespuestaIncidenciaTraslado respuesta;

  @override
  Widget build(BuildContext context) {
    final ResolucionIncidenciaTraslado? resolucion = respuesta.resolucion;
    final Color color = resolucion == null ? AppColors.info : IncidenciaServicioFormato.color(resolucion);
    final String? mensaje = respuesta.mensaje;
    final String? nuevaHora = respuesta.nuevaHora;
    final List<String> partes = <String>[
      IncidenciaServicioFormato.fechaHora(respuesta.fecha.toLocal()),
      if (resolucion != null) resolucion.label,
      if (nuevaHora != null && nuevaHora.isNotEmpty) 'nueva hora $nuevaHora',
      if (respuesta.usuarioNombre != null) respuesta.usuarioNombre!.toUpperCase(),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            resolucion == null ? Icons.support_agent : IncidenciaServicioFormato.icono(resolucion),
            size: 14,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              mensaje == null || mensaje.isEmpty ? partes.join(' · ') : '${partes.join(' · ')}\n$mensaje',
              style: GoogleFonts.inter(fontSize: 11, color: AppColors.gray700, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}
