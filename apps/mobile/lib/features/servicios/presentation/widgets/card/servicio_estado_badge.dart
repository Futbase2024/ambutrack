import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'traslado_card_partes.dart';

/// Estilo del badge según el momento del servicio (paleta Stitch)
typedef _EstiloBadge = ({Color fondo, Color texto, Color? punto});

/// Badge pill del estado de un traslado, ajustado al ancho del texto
///
/// - Pendiente de empezar: azul suave sin punto
/// - Camino del origen: azul info · En origen: ámbar · Con paciente: verde
/// - Finalizado: neutro · No realizado / suspendido: rojo
class ServicioEstadoBadge extends StatelessWidget {
  const ServicioEstadoBadge({super.key, required this.estado});

  final EstadoTraslado? estado;

  static _EstiloBadge _estilo(EstadoTraslado? e) {
    switch (e) {
      case EstadoTraslado.recibido:
      case EstadoTraslado.recibidoConductor:
        return (fondo: AppColors.info.withValues(alpha: 0.15), texto: AppColors.onPrimarySoft, punto: AppColors.info);
      case EstadoTraslado.enOrigen:
        return (fondo: AppColors.warning.withValues(alpha: 0.15), texto: AppColors.onSurface, punto: AppColors.warning);
      case EstadoTraslado.saliendoOrigen:
      case EstadoTraslado.enTransito:
      case EstadoTraslado.enDestino:
        return (fondo: AppColors.secondarySoft, texto: AppColors.onSurface, punto: AppColors.secondary);
      case EstadoTraslado.finalizado:
        return (fondo: AppColors.surfaceSubtle, texto: AppColors.onSurface, punto: null);
      case EstadoTraslado.noRealizado:
      case EstadoTraslado.suspendido:
      case EstadoTraslado.cancelado:
      case EstadoTraslado.anulado:
        return (fondo: AppColors.error.withValues(alpha: 0.1), texto: AppColors.error, punto: null);
      default:
        return (fondo: AppColors.primarySoft, texto: AppColors.primary, punto: null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final _EstiloBadge estilo = _estilo(estado);
    final Color? punto = estilo.punto;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: estilo.fondo, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (punto != null) ...<Widget>[
            Container(width: 8, height: 8, decoration: BoxDecoration(color: punto, shape: BoxShape.circle)),
            const SizedBox(width: 6),
          ],
          Text(
            _capitalizar(etiquetaEstadoCard(estado)),
            style: AppTextStyles.caption.copyWith(fontSize: 13, color: estilo.texto),
          ),
        ],
      ),
    );
  }

  /// "EN RUTA" / "En Origen" → "En ruta" / "En origen"
  static String _capitalizar(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();
}
