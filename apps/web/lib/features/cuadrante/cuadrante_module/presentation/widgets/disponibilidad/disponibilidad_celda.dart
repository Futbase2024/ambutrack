import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:material_ui/material_ui.dart';

/// Ancho de la columna de nombres de la matriz
const double kMatrizColNombre = 240;

/// Ancho de la columna de total semanal
const double kMatrizColTotal = 96;

/// Celda "programado/requerido" de la matriz de disponibilidad
class DisponibilidadCelda extends StatelessWidget {
  const DisponibilidadCelda({
    required this.celda,
    this.diaPlanificado = true,
    this.seleccionada = false,
    this.destacada = false,
    this.onTap,
    super.key,
  });

  final CoberturaCelda celda;
  final bool diaPlanificado;
  final bool seleccionada;

  /// Filas de grupo / total: texto en negrita
  final bool destacada;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final NivelCobertura n = celda.nivel(diaPlanificado: diaPlanificado);
    if (n == NivelCobertura.sinNecesidad) {
      return const Center(child: Text('—', style: TextStyle(color: AppColors.gray300)));
    }
    final IconData? icono = CoberturaEstilos.icono(n);
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: CoberturaEstilos.fondo(n),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: seleccionada
              ? const BorderSide(color: AppColors.primary, width: 2)
              : BorderSide(color: CoberturaEstilos.color(n).withValues(alpha: 0.3)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '${celda.programado}/${celda.requerido}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: destacada ? FontWeight.w800 : FontWeight.w600,
                    color: CoberturaEstilos.texto(n),
                  ),
                ),
                if (icono != null) ...<Widget>[
                  const SizedBox(width: 3),
                  Icon(icono, size: 12, color: CoberturaEstilos.color(n)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Celda de total semanal con porcentaje y barra
class DisponibilidadTotalCelda extends StatelessWidget {
  const DisponibilidadTotalCelda({required this.celda, super.key});

  final CoberturaCelda celda;

  @override
  Widget build(BuildContext context) {
    if (celda.requerido == 0) {
      return const Center(child: Text('—', style: TextStyle(color: AppColors.gray300)));
    }
    final NivelCobertura n = celda.nivel();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.spacingSmall),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            '${celda.porcentaje}%',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: CoberturaEstilos.texto(n)),
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: (celda.programado / celda.requerido).clamp(0, 1).toDouble(),
              minHeight: 4,
              color: CoberturaEstilos.color(n),
              backgroundColor: AppColors.gray100,
            ),
          ),
        ],
      ),
    );
  }
}
