import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:material_ui/material_ui.dart';

/// Pantalla final del asistente: qué se transfirió y qué falló
class TransferenciaResultadoView extends StatelessWidget {
  const TransferenciaResultadoView({required this.resultados, required this.matricula, super.key});

  final List<TransferenciaResultado> resultados;
  final String matricula;

  @override
  Widget build(BuildContext context) {
    final int ok = resultados.where((TransferenciaResultado r) => r.ok).length;
    final bool todoOk = ok == resultados.length;
    final Color color = todoOk ? AppColors.success : (ok == 0 ? AppColors.error : AppColors.warning);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 8),
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(
              todoOk ? Icons.check_circle_outline : Icons.warning_amber_rounded,
              size: 48,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          todoOk ? 'Material entregado a $matricula' : 'Transferencia incompleta',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.gray900),
        ),
        const SizedBox(height: 6),
        Text(
          todoOk
              ? 'Se han transferido los ${resultados.length} lotes y el stock del vehículo ya está actualizado.'
              : 'Se transfirieron $ok de ${resultados.length} lotes. Revisa los que fallaron.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.gray600, height: 1.4),
        ),
        const SizedBox(height: 20),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            children: <Widget>[
              for (final TransferenciaResultado r in resultados) _ResultadoFila(resultado: r),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultadoFila extends StatelessWidget {
  const _ResultadoFila({required this.resultado});

  final TransferenciaResultado resultado;

  @override
  Widget build(BuildContext context) {
    final TransferenciaItem i = resultado.item;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            resultado.ok ? Icons.check_circle : Icons.cancel,
            size: 18,
            color: resultado.ok ? AppColors.success : AppColors.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${i.productoNombre} · lote ${TransferenciaFormato.lote(i.lote.lote)}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                if (!resultado.ok)
                  Text(resultado.error!, style: const TextStyle(fontSize: 12, color: AppColors.error)),
              ],
            ),
          ),
          Text(
            TransferenciaFormato.unidades(i.cantidad, i.unidad),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
