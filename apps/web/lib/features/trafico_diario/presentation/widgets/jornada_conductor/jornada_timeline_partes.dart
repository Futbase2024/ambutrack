import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_servicio_formato.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:material_ui/material_ui.dart';

/// Tramo de un traslado en la línea de tiempo, con su carril
class JornadaBarra {
  const JornadaBarra({
    required this.traslado,
    required this.inicio,
    required this.fin,
    required this.carril,
    required this.orden,
  });

  final TrasladoEntity traslado;
  final DateTime inicio;
  final DateTime fin;
  final int carril;

  /// Mismo número que en la lista (null = cancelado / no realizado / anulado)
  final int? orden;

  bool get cancelado => orden == null;
}

/// La barra está en horas reales (el traslado ya empezó)
bool _real(TrasladoEntity t) => t.fechaRecibidoConductor != null || t.fechaEnOrigen != null;

/// Barra de un traslado. Los cancelados se pintan con contorno y su icono de estado.
class JornadaTimelineBarra extends StatelessWidget {
  const JornadaTimelineBarra({
    required this.barra,
    required this.conflicto,
    required this.paciente,
    required this.onTap,
    super.key,
  });

  final JornadaBarra barra;
  final bool conflicto;
  final String paciente;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = barra.traslado;
    final Color color = JornadaFormat.colorEstado(t.estado);
    final String estado = JornadaFormat.estado(t.estado);
    final String cabecera = barra.cancelado ? estado : '${barra.orden} · $estado';
    return Tooltip(
      message:
          '$cabecera${paciente.isEmpty ? '' : ' · $paciente'}\n'
          'Programado ${JornadaFormat.hhmm(t.horaProgramada)} · '
          '${_real(t) ? 'Real' : 'Estimado'} ${JornadaFormat.hhmm(barra.inicio)}–${JornadaFormat.hhmm(barra.fin)}'
          '${conflicto ? '\n⚠ Tiene conflictos' : ''}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: barra.cancelado ? color.withValues(alpha: 0.12) : color.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(4),
            border: conflicto
                ? Border.all(color: AppColors.error, width: 2)
                : (barra.cancelado ? Border.all(color: color.withValues(alpha: 0.7)) : null),
          ),
          child: barra.cancelado
              ? Icon(JornadaFormat.iconoEstado(t.estado), size: 12, color: color)
              : Text(
                  '${barra.orden}',
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                ),
        ),
      ),
    );
  }
}

/// Marca de una incidencia de servicio a la hora en que se reportó
class JornadaTimelineIncidencia extends StatelessWidget {
  const JornadaTimelineIncidencia({required this.incidencia, required this.onTap, super.key});

  final IncidenciaTrasladoEntity incidencia;
  final VoidCallback onTap;

  String get _texto {
    final IncidenciaTrasladoEntity i = incidencia;
    final DateTime reporte = i.fechaReporte.toLocal();
    final String? nota = i.notaConductor;
    return <String>[
      '⚠ Incidencia ${IncidenciaServicioFormato.hora(reporte)} · ${i.estado.label}',
      i.mensaje,
      if (nota != null && nota.trim().isNotEmpty) 'Nota: ${nota.trim()}',
      for (final RespuestaIncidenciaTraslado r in i.respuestas) _respuesta(r),
      if (i.respuestas.isEmpty && i.resolucion != null) 'Resolución: ${i.resolucion!.label}',
    ].join('\n');
  }

  static String _respuesta(RespuestaIncidenciaTraslado r) {
    final String hora = r.nuevaHora == null ? '' : ' a las ${r.nuevaHora}';
    final String? m = r.mensaje;
    final String mensaje = m == null || m.isEmpty ? '' : ': $m';
    return '${IncidenciaServicioFormato.hora(r.fecha.toLocal())} ${r.resolucion?.label ?? 'Respuesta'}$hora$mensaje';
  }

  @override
  Widget build(BuildContext context) {
    final Color color = IncidenciaServicioFormato.colorEstado(incidencia.estado);
    return Tooltip(
      message: _texto,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
          child: Icon(Icons.priority_high_rounded, size: 11, color: color),
        ),
      ),
    );
  }
}

/// Línea vertical con etiqueta (fichaje, ahora)
class JornadaTimelineMarca extends StatelessWidget {
  const JornadaTimelineMarca({required this.x, required this.color, required this.texto, super.key});

  final double x;
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: x - 1,
      top: 12,
      bottom: -12,
      child: Tooltip(
        message: texto,
        child: Column(
          children: <Widget>[
            Expanded(child: Container(width: 2, color: color)),
            Text(texto, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      ),
    );
  }
}
