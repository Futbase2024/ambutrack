import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:material_ui/material_ui.dart';

/// Leyenda compacta de niveles de cobertura
class CoberturaLeyenda extends StatelessWidget {
  const CoberturaLeyenda({super.key});

  static const List<NivelCobertura> _niveles = <NivelCobertura>[
    NivelCobertura.sinPlanificar,
    NivelCobertura.critico,
    NivelCobertura.bajo,
    NivelCobertura.cubierto,
    NivelCobertura.exceso,
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSizes.spacingMedium,
      runSpacing: AppSizes.spacingXs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        for (final NivelCobertura n in _niveles)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: n == NivelCobertura.sinPlanificar ? Colors.white : CoberturaEstilos.color(n),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: CoberturaEstilos.color(n)),
                ),
              ),
              const SizedBox(width: AppSizes.spacingXs),
              Text(n.etiqueta, style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
            ],
          ),
      ],
    );
  }
}

/// Barra fina de progreso coloreada por nivel
class CoberturaBarra extends StatelessWidget {
  const CoberturaBarra({required this.celda, this.diaPlanificado = true, this.alto = 6, super.key});

  final CoberturaCelda celda;
  final bool diaPlanificado;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final NivelCobertura n = celda.nivel(diaPlanificado: diaPlanificado);
    final double v = celda.requerido == 0 ? 0 : (celda.programado / celda.requerido).clamp(0, 1).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(alto / 2),
      child: LinearProgressIndicator(
        value: v,
        minHeight: alto,
        color: CoberturaEstilos.color(n),
        backgroundColor: AppColors.gray100,
      ),
    );
  }
}
