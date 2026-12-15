import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/form/almacen_cantidad_stepper.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 1 de la transferencia de un lote: elegir lote (FEFO recomendado) y cantidad
class PasoLote extends StatelessWidget {
  const PasoLote({
    required this.producto,
    required this.lotes,
    required this.seleccionado,
    required this.onLote,
    required this.cantidad,
    required this.onCantidad,
    super.key,
  });

  final ProductoEntity? producto;

  /// Lotes válidos en orden FEFO (el primero es el recomendado)
  final List<StockEntity> lotes;
  final StockEntity? seleccionado;
  final ValueChanged<StockEntity> onLote;
  final int cantidad;
  final ValueChanged<int> onCantidad;

  @override
  Widget build(BuildContext context) {
    final StockEntity? sel = seleccionado;
    if (lotes.isEmpty) {
      return const TransferenciaAviso(
        texto: 'No hay lotes de este producto con unidades disponibles y sin caducar.',
        color: AppColors.warning,
        icon: Icons.warning_amber_rounded,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const TransferenciaSeccion(
          'Lotes disponibles',
          trailing: Text(
            'Ordenados por caducidad (FEFO)',
            style: TextStyle(fontSize: 12, color: AppColors.gray500),
          ),
        ),
        for (int i = 0; i < lotes.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LoteOpcionTile(
              lote: lotes[i],
              recomendado: i == 0,
              seleccionado: lotes[i].id == sel?.id,
              unidad: producto?.unidadMedida,
              onTap: () => onLote(lotes[i]),
            ),
          ),
        const SizedBox(height: 12),
        if (sel != null && sel.id != lotes.first.id)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: TransferenciaAviso(
              texto: 'Hay un lote que caduca antes. Podrás usar este, pero en la confirmación '
                  'tendrás que indicar el motivo.',
              color: AppColors.warning,
              icon: Icons.warning_amber_rounded,
            ),
          ),
        const TransferenciaSeccion('Cantidad a transferir'),
        Row(
          children: <Widget>[
            SizedBox(
              width: 220,
              child: AlmacenCantidadStepper(
                value: cantidad.toDouble(),
                min: 1,
                max: sel?.cantidadDisponible.floorToDouble(),
                unit: producto?.unidadMedida,
                onChanged: (double v) => onCantidad(v.toInt()),
              ),
            ),
            const SizedBox(width: 14),
            if (sel != null)
              Text(
                'de ${TransferenciaFormato.unidades(sel.cantidadDisponible, producto?.unidadMedida)} disponibles',
                style: const TextStyle(fontSize: 13, color: AppColors.gray500),
              ),
          ],
        ),
      ],
    );
  }
}

/// Tarjeta seleccionable de un lote del almacén
class LoteOpcionTile extends StatelessWidget {
  const LoteOpcionTile({
    required this.lote,
    required this.recomendado,
    required this.seleccionado,
    required this.onTap,
    this.unidad,
    super.key,
  });

  final StockEntity lote;
  final bool recomendado;
  final bool seleccionado;
  final VoidCallback onTap;
  final String? unidad;

  @override
  Widget build(BuildContext context) {
    final Color cad = TransferenciaFormato.caducidadColor(lote.fechaCaducidad);
    final int? dias = TransferenciaFormato.diasHasta(lote.fechaCaducidad);
    return Material(
      color: seleccionado ? AppColors.primary.withValues(alpha: 0.05) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: seleccionado ? AppColors.primary : AppColors.outline, width: seleccionado ? 1.6 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              Icon(
                seleccionado ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: seleccionado ? AppColors.primary : AppColors.gray400,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Lote ${TransferenciaFormato.lote(lote.lote)}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.gray900),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lote.ubicacionFisica ?? 'Sin ubicación',
                      style: const TextStyle(fontSize: 12, color: AppColors.gray500),
                    ),
                  ],
                ),
              ),
              if (recomendado) ...<Widget>[
                const TransferenciaBadge(label: 'Recomendado', color: AppColors.success, icon: Icons.verified_outlined),
                const SizedBox(width: 10),
              ],
              SizedBox(
                width: 150,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      TransferenciaFormato.fecha(lote.fechaCaducidad),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cad),
                    ),
                    if (dias != null)
                      Text('caduca en $dias días', style: const TextStyle(fontSize: 11.5, color: AppColors.gray500)),
                  ],
                ),
              ),
              SizedBox(
                width: 110,
                child: Text(
                  TransferenciaFormato.unidades(lote.cantidadDisponible, unidad),
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gray800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
