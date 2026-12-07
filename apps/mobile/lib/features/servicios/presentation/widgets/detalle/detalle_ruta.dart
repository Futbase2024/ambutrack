import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../traslado_formato.dart';
import 'detalle_ruta_punto.dart';
import 'detalle_seccion.dart';

/// Sección RUTA: origen y destino con botón "Ir" (navegador) y prioridad.
/// Los requisitos del paciente van en `DetalleMovilidad`.
class DetalleRuta extends StatelessWidget {
  const DetalleRuta({super.key, required this.traslado, this.paciente, this.centroOrigen, this.centroDestino});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  /// Centros resueltos (dirección real para navegar); null si no aplica o aún no cargó
  final CentroHospitalarioEntity? centroOrigen;
  final CentroHospitalarioEntity? centroDestino;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    return DetalleSeccion(
      icon: Icons.route,
      titulo: 'RUTA · ${TrasladoFormato.fecha(t)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DetalleRutaPunto(
            punto: PuntoRuta.desde(
              etiqueta: 'ORIGEN',
              color: AppColors.success,
              tipo: t.tipoOrigen,
              valor: t.origen,
              ubicacionCentro: t.origenUbicacionCentro,
              centro: centroOrigen,
              paciente: paciente,
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 5),
            child: SizedBox(height: 20, child: VerticalDivider(width: 2, thickness: 2, color: AppColors.gray300)),
          ),
          DetalleRutaPunto(
            punto: PuntoRuta.desde(
              etiqueta: 'DESTINO',
              color: AppColors.error,
              tipo: t.tipoDestino,
              valor: t.destino,
              ubicacionCentro: t.destinoUbicacionCentro,
              centro: centroDestino,
              paciente: paciente,
            ),
          ),
          if (t.prioridad <= 3) ...<Widget>[
            const SizedBox(height: AppSizes.spacingMedium),
            const _Etiqueta(icon: Icons.priority_high, texto: 'PRIORIDAD ALTA', color: AppColors.highPriority),
          ],
        ],
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.icon, required this.texto, this.color = AppColors.gray700});

  final IconData icon;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(texto, style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
