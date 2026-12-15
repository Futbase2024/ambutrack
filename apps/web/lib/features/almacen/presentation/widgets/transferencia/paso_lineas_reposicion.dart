import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/form/almacen_cantidad_stepper.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 2 de la reposición completa: qué le falta al vehículo y cuánto se repone de cada cosa
class PasoLineasReposicion extends StatelessWidget {
  const PasoLineasReposicion({
    required this.vehiculo,
    required this.lineas,
    required this.onCantidad,
    required this.onAlternar,
    required this.onTodas,
    super.key,
  });

  final VehiculoEntity vehiculo;
  final List<LineaReposicion> lineas;
  final void Function(int index, int cantidad) onCantidad;
  /// Incluye o excluye la línea indicada por su posición
  final ValueChanged<int> onAlternar;
  final void Function({required bool incluir}) onTodas;

  @override
  Widget build(BuildContext context) {
    if (lineas.isEmpty) {
      return _DotacionCompleta(matricula: vehiculo.matricula);
    }
    final List<LineaReposicion> incluidas = lineas.where((LineaReposicion l) => l.incluida).toList();
    final int unidades = incluidas.fold<int>(0, (int a, LineaReposicion l) => a + l.cantidad);
    final int sinStock = lineas.where((LineaReposicion l) => l.sinStockAlmacen).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TransferenciaAviso(
          texto: '${vehiculo.matricula} tiene ${lineas.length} '
              '${lineas.length == 1 ? 'artículo incompleto' : 'artículos incompletos'} en su dotación. '
              'Las cantidades propuestas salen de los lotes que antes caducan.',
        ),
        if (sinStock > 0) ...<Widget>[
          const SizedBox(height: 8),
          TransferenciaAviso(
            texto: '$sinStock ${sinStock == 1 ? 'artículo no tiene' : 'artículos no tienen'} stock válido '
                'en el almacén y no se pueden reponer ahora.',
            color: AppColors.warning,
            icon: Icons.warning_amber_rounded,
          ),
        ],
        const SizedBox(height: 16),
        TransferenciaSeccion(
          'A reponer',
          trailing: Row(
            children: <Widget>[
              Text(
                '${incluidas.length} de ${lineas.length} · $unidades unidades',
                style: const TextStyle(fontSize: 12, color: AppColors.gray500),
              ),
              const SizedBox(width: 8),
              TextButton(onPressed: () => onTodas(incluir: true), child: const Text('Todas')),
              TextButton(onPressed: () => onTodas(incluir: false), child: const Text('Ninguna')),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            children: <Widget>[
              const _Cabecera(),
              for (int i = 0; i < lineas.length; i++) ...<Widget>[
                const Divider(height: 1, color: AppColors.outline),
                _LineaFila(
                  linea: lineas[i],
                  onCantidad: (int v) => onCantidad(i, v),
                  onAlternar: () => onAlternar(i),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  static const TextStyle _s = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.gray500);

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(52, 10, 14, 10),
      child: Row(
        children: <Widget>[
          Expanded(flex: 5, child: Text('ARTÍCULO', style: _s)),
          Expanded(flex: 2, child: Text('TIENE / PIDE', style: _s)),
          Expanded(flex: 4, child: Text('LOTE FEFO (ALMACÉN)', style: _s)),
          SizedBox(width: 150, child: Text('REPONER', style: _s)),
        ],
      ),
    );
  }
}

class _LineaFila extends StatelessWidget {
  const _LineaFila({required this.linea, required this.onCantidad, required this.onAlternar});

  final LineaReposicion linea;
  final ValueChanged<int> onCantidad;
  final VoidCallback onAlternar;

  @override
  Widget build(BuildContext context) {
    final StockVehiculoEntity l = linea.linea;
    final bool deshabilitada = linea.sinStockAlmacen;
    return Opacity(
      opacity: deshabilitada ? 0.55 : 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
        child: Row(
          children: <Widget>[
            Checkbox(
              value: linea.incluida,
              onChanged: deshabilitada ? null : (bool? _) => onAlternar(),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l.productoNombre ?? l.nombreComercial ?? 'Producto',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.gray900),
                  ),
                  if ((l.seccion ?? l.categoriaNombre) != null)
                    Text(
                      (l.seccion ?? l.categoriaNombre)!,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.gray500),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('${l.cantidadActual} / ${l.cantidadMinima ?? 0}', style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 2),
                  TransferenciaBadge(label: 'Faltan ${linea.faltan}', color: AppColors.warning),
                ],
              ),
            ),
            Expanded(flex: 4, child: _LotesResumen(linea: linea)),
            SizedBox(
              width: 150,
              child: deshabilitada
                  ? const TransferenciaBadge(label: 'Sin stock en almacén', color: AppColors.error)
                  : AlmacenCantidadStepper(
                      value: linea.cantidad.toDouble(),
                      max: linea.disponibleAlmacen.toDouble(),
                      onChanged: (double v) => onCantidad(v.toInt()),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LotesResumen extends StatelessWidget {
  const _LotesResumen({required this.linea});

  final LineaReposicion linea;

  @override
  Widget build(BuildContext context) {
    if (linea.lotesFefo.isEmpty) {
      return const Text('—', style: TextStyle(color: AppColors.gray400));
    }
    final StockEntity primero = linea.lotesFefo.first;
    final int extra = linea.lotesFefo.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Lote ${TransferenciaFormato.lote(primero.lote)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        Text(
          'Cad. ${TransferenciaFormato.fecha(primero.fechaCaducidad)}'
          '${extra > 0 ? ' · +$extra ${extra == 1 ? 'lote' : 'lotes'}' : ''}'
          ' · ${linea.disponibleAlmacen} disp.',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, color: TransferenciaFormato.caducidadColor(primero.fechaCaducidad)),
        ),
      ],
    );
  }
}

class _DotacionCompleta extends StatelessWidget {
  const _DotacionCompleta({required this.matricula});

  final String matricula;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.verified_outlined, size: 48, color: AppColors.success),
          ),
          const SizedBox(height: 16),
          Text(
            'La dotación de $matricula está completa',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
          const SizedBox(height: 6),
          const Text(
            'No hay material sanitario pendiente de reponer.',
            style: TextStyle(fontSize: 14, color: AppColors.gray600),
          ),
        ],
      ),
    );
  }
}
