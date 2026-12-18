import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../card/servicio_ruta_info.dart';
import '../estado_traslado_ui.dart';
import 'detalle_acciones_externas.dart';
import 'detalle_llamar.dart';
import 'detalle_ruta_punto.dart';
import 'detalle_seccion.dart';

/// Tarjeta ORIGEN y DESTINO con "Llamar" (paciente) y "Navegar"
///
/// "Navegar" lleva al origen hasta recoger al paciente y después al destino.
/// Tocar cualquiera de los dos puntos abre el navegador hacia ese punto.
/// Con el traslado cerrado (finalizado, anulado...) solo se consulta: ni
/// llamar ni navegar.
class DetalleRuta extends StatelessWidget {
  const DetalleRuta({super.key, required this.traslado, required this.origen, required this.destino, this.paciente});

  final TrasladoEntity traslado;
  final PuntoRuta origen;
  final PuntoRuta destino;
  final PacienteEntity? paciente;

  /// Hasta "salida de origen" (paciente a bordo) el siguiente punto es el origen
  static bool vaHaciaOrigen(TrasladoEntity t) {
    final EstadoTraslado? e = EstadoTraslado.fromValue(t.estado);
    return e == null || e.indicePaso < 2;
  }

  static VoidCallback? _navegar(BuildContext context, PuntoRuta p, {required bool activo}) {
    final String? destino = activo ? p.navegarA : null;
    return destino == null ? null : () => DetalleAccionesExternas.navegar(context, destino);
  }

  @override
  Widget build(BuildContext context) {
    final bool activo = traslado.estaEnCurso;
    final bool haciaOrigen = vaHaciaOrigen(traslado);
    final PuntoRuta siguiente = haciaOrigen ? origen : destino;
    return DetalleTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DetalleRutaPunto(
            punto: origen,
            icon: Icons.radio_button_checked,
            onNavegar: _navegar(context, origen, activo: activo),
          ),
          const SizedBox(height: 12),
          DetalleRutaPunto(
            punto: destino,
            icon: Icons.flag_outlined,
            onNavegar: _navegar(context, destino, activo: activo),
          ),
          // Ruta compartida: parada, recogida estimada y cita (sin ruta: solo la cita)
          ServicioRutaInfo(traslado: traslado),
          if (traslado.prioridad <= 3) ...<Widget>[
            const SizedBox(height: 12),
            const _PrioridadAlta(),
          ],
          if (activo) ...<Widget>[
            const SizedBox(height: AppSizes.spacingMedium),
            Row(
              children: <Widget>[
                Expanded(child: DetalleBotonLlamar(paciente: paciente)),
                const SizedBox(width: 12),
                Expanded(
                  child: _BotonNavegar(
                    texto: haciaOrigen ? 'Al origen' : 'Al destino',
                    onPressed: _navegar(context, siguiente, activo: activo),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Botón tintado "Navegar" (fondo primario suave)
class _BotonNavegar extends StatelessWidget {
  const _BotonNavegar({required this.texto, required this.onPressed});

  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Navegar ${texto.toLowerCase()}',
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.navigation, size: 20),
        label: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primarySoft,
          foregroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.surfaceSubtle,
          minimumSize: const Size.fromHeight(48),
          textStyle: AppTextStyles.subtitle,
          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

class _PrioridadAlta extends StatelessWidget {
  const _PrioridadAlta();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.highPriority.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.priority_high, size: 16, color: AppColors.highPriority),
              const SizedBox(width: 4),
              Text(
                'PRIORIDAD ALTA',
                style: AppTextStyles.caption.copyWith(color: AppColors.highPriority, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
