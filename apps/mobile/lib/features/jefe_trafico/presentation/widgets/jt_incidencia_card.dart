import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../utils/jt_formato.dart';

/// Tarjeta de una incidencia de servicio con sus acciones
class JtIncidenciaCard extends StatelessWidget {
  const JtIncidenciaCard({super.key, required this.incidencia, required this.onDecidir, required this.onVerTraslado});

  final IncidenciaTrasladoEntity incidencia;
  final VoidCallback? onDecidir;
  final VoidCallback onVerTraslado;

  @override
  Widget build(BuildContext context) {
    final IncidenciaTrasladoEntity i = incidencia;
    final String? respuesta = i.respuestaCoordinacion;
    return AppTarjeta(
      colorBorde: i.estado == EstadoIncidenciaTraslado.abierta ? AppColors.error.withValues(alpha: 0.5) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Cabecera(incidencia: i),
          const SizedBox(height: 8),
          _DatosTraslado(resumen: i.traslado),
          const SizedBox(height: 4),
          Text(
            '${i.reportadoPorNombre.toUpperCase()} · ${antiguedad(i.fechaReporte)}',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
          if (respuesta != null && respuesta.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text('Coordinación: $respuesta', style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
          ],
          const SizedBox(height: 12),
          _Acciones(onDecidir: onDecidir, onVerTraslado: onVerTraslado),
        ],
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.incidencia});

  final IncidenciaTrasladoEntity incidencia;

  @override
  Widget build(BuildContext context) {
    final String? nota = incidencia.notaConductor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Text(
                incidencia.mensaje,
                style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            AppBadgeEstado(estilo: estiloIncidenciaServicio(incidencia)),
          ],
        ),
        if (nota != null && nota.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            '"${nota.trim()}"',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontStyle: FontStyle.italic),
          ),
        ],
      ],
    );
  }
}

class _Acciones extends StatelessWidget {
  const _Acciones({required this.onDecidir, required this.onVerTraslado});

  final VoidCallback? onDecidir;
  final VoidCallback onVerTraslado;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        TextButton.icon(
          onPressed: onVerTraslado,
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: const Text('Ver traslado'),
        ),
        const Spacer(),
        FilledButton.icon(
          onPressed: onDecidir,
          icon: const Icon(Icons.gavel_rounded, size: 18),
          label: const Text('Decidir'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}

class _DatosTraslado extends StatelessWidget {
  const _DatosTraslado({required this.resumen});

  final IncidenciaTrasladoResumen? resumen;

  @override
  Widget build(BuildContext context) {
    final IncidenciaTrasladoResumen? r = resumen;
    if (r == null) {
      return const SizedBox.shrink();
    }
    final String cabecera = <String?>[
      r.horaProgramada,
      r.esIda ? 'Ida' : (r.tipoTraslado == null ? null : 'Vuelta'),
      r.pacienteNombre?.toUpperCase(),
      r.matriculaVehiculo?.toUpperCase(),
    ].whereType<String>().join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(cabecera, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
        Text(
          '${lugarTraslado(r.origen, null)} → ${lugarTraslado(r.destino, null)}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
        ),
        for (final TelefonoContacto tel in r.telefonos)
          Text(
            '${tel.etiqueta}: ${tel.numero}',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
      ],
    );
  }
}
