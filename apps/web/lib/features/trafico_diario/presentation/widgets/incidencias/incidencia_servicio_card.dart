import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_ediciones_conductor.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_servicio_formato.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta de una incidencia en la bandeja de coordinación
class IncidenciaServicioCard extends StatelessWidget {
  const IncidenciaServicioCard({required this.incidencia, this.onGestionar, super.key});

  final IncidenciaTrasladoEntity incidencia;

  /// null = resuelta (solo lectura)
  final VoidCallback? onGestionar;

  @override
  Widget build(BuildContext context) {
    final IncidenciaTrasladoEntity i = incidencia;
    final Color color = IncidenciaServicioFormato.colorEstado(i.estado);
    final TextStyle base = GoogleFonts.inter(fontSize: 13, color: AppColors.gray700);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.spacingMedium),
      padding: const EdgeInsets.all(AppSizes.padding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: <BoxShadow>[BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(i.pendiente ? Icons.warning_amber_rounded : Icons.check_circle_outline, color: color, size: 28),
          const SizedBox(width: AppSizes.spacingMedium),
          Expanded(child: _Cuerpo(incidencia: i, base: base)),
          const SizedBox(width: AppSizes.spacingMedium),
          if (onGestionar != null)
            ElevatedButton.icon(
              onPressed: onGestionar,
              icon: const Icon(Icons.support_agent, size: 18),
              label: const Text('Gestionar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            )
          else if (i.resolucion != null)
            IncidenciaResolucionBadge(resolucion: i.resolucion!),
        ],
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.incidencia, required this.base});

  final IncidenciaTrasladoEntity incidencia;
  final TextStyle base;

  @override
  Widget build(BuildContext context) {
    final IncidenciaTrasladoEntity i = incidencia;
    final UbicacionEntity? u = i.ubicacion;
    final String cabecera = <String>[
      '${IncidenciaServicioFormato.hora(i.fechaReporte)} · ${IncidenciaServicioFormato.haceMinutos(i.fechaReporte)}',
      if (i.traslado?.matriculaVehiculo != null) i.traslado!.matriculaVehiculo!,
      i.reportadoPorNombre,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(cabecera, style: base.copyWith(fontSize: 12, color: AppColors.gray500)),
        const SizedBox(height: 4),
        Text(
          IncidenciaServicioFormato.resumenTraslado(i.traslado),
          style: base.copyWith(fontWeight: FontWeight.w700, color: AppColors.gray900, fontSize: 14),
        ),
        if (i.traslado?.origen != null)
          Text('${i.traslado!.origen} → ${i.traslado!.destino ?? ''}', style: base.copyWith(fontSize: 12)),
        const SizedBox(height: 8),
        Text(
          '"${i.mensaje}"',
          style: base.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.gray800),
        ),
        if (i.notaConductor != null) Text('Nota: ${i.notaConductor}', style: base),
        if (u != null)
          Text(
            'Ubicación registrada: ${u.latitud.toStringAsFixed(5)}, ${u.longitud.toStringAsFixed(5)}',
            style: base.copyWith(fontSize: 12, color: AppColors.gray500),
          ),
        IncidenciaEdicionesConductor(actualizaciones: i.actualizaciones),
        for (final RespuestaIncidenciaTraslado r in i.respuestas)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${IncidenciaServicioFormato.hora(r.fecha)} ${r.usuarioNombre ?? 'Coordinación'}: '
              '${r.resolucion?.label ?? ''}${r.mensaje != null ? ' — "${r.mensaje}"' : ''}',
              style: base.copyWith(fontSize: 12, color: AppColors.info),
            ),
          ),
        if (i.resolucion == ResolucionIncidenciaTraslado.localizadoPorConductor)
          Text('Cerrada por el conductor: paciente localizado', style: base.copyWith(color: AppColors.success)),
      ],
    );
  }
}

/// Badge de la resolución ajustado al texto
class IncidenciaResolucionBadge extends StatelessWidget {
  const IncidenciaResolucionBadge({required this.resolucion, super.key});

  final ResolucionIncidenciaTraslado resolucion;

  @override
  Widget build(BuildContext context) {
    final Color color = IncidenciaServicioFormato.color(resolucion);
    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(IncidenciaServicioFormato.icono(resolucion), size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                resolucion.label.toUpperCase(),
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
