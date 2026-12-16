import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/form/almacen_cantidad_stepper.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:flutter/material.dart';

/// Paso 2 de "Mover desde vehículo": qué lotes salen del vehículo y cuántas unidades
class PasoLotesVehiculo extends StatefulWidget {
  const PasoLotesVehiculo({
    required this.vehiculo,
    required this.lotes,
    required this.onCantidad,
    required this.onAlternar,
    required this.onTodos,
    super.key,
  });

  final VehiculoEntity vehiculo;
  final List<LoteMovible> lotes;
  final void Function(int index, int cantidad) onCantidad;
  final ValueChanged<int> onAlternar;
  final void Function({required bool incluir}) onTodos;

  @override
  State<PasoLotesVehiculo> createState() => _PasoLotesVehiculoState();
}

class _PasoLotesVehiculoState extends State<PasoLotesVehiculo> {
  String _query = '';

  bool _visible(LoteMovible l) {
    final String q = _query.trim().toLowerCase();
    return q.isEmpty || '${l.productoNombre} ${l.lote.lote ?? ''}'.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final List<LoteMovible> lotes = widget.lotes;
    if (lotes.isEmpty) {
      return _SinMaterial(matricula: widget.vehiculo.matricula);
    }
    final List<LoteMovible> elegidos = lotes.where((LoteMovible l) => l.incluido).toList();
    final int unidades = elegidos.fold<int>(0, (int a, LoteMovible l) => a + l.cantidad);
    final int caducados = lotes.where((LoteMovible l) => l.caducado).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TransferenciaAviso(
          texto: 'Marca los lotes que salen de ${widget.vehiculo.matricula} y ajusta las unidades. '
              'Cada lote conserva su número y su caducidad al llegar al destino.',
        ),
        if (caducados > 0) ...<Widget>[
          const SizedBox(height: 8),
          TransferenciaAviso(
            texto: '$caducados ${caducados == 1 ? 'lote está caducado' : 'lotes están caducados'}: no se pueden '
                'mover, hay que darlos de baja desde el equipamiento del vehículo.',
            color: AppColors.warning,
            icon: Icons.warning_amber_rounded,
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: 320,
          child: TextField(
            onChanged: (String v) => setState(() => _query = v),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Buscar producto o lote',
              prefixIcon: const Icon(Icons.search, size: 18),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TransferenciaSeccion(
          'Material del vehículo',
          trailing: Row(
            children: <Widget>[
              Text(
                '${elegidos.length} de ${lotes.length} lotes · $unidades unidades',
                style: const TextStyle(fontSize: 12, color: AppColors.gray500),
              ),
              const SizedBox(width: 8),
              TextButton(onPressed: () => widget.onTodos(incluir: true), child: const Text('Todos')),
              TextButton(onPressed: () => widget.onTodos(incluir: false), child: const Text('Ninguno')),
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
              for (int i = 0; i < lotes.length; i++)
                if (_visible(lotes[i])) ...<Widget>[
                  const Divider(height: 1, color: AppColors.outline),
                  _LoteFila(
                    item: lotes[i],
                    onCantidad: (int v) => widget.onCantidad(i, v),
                    onAlternar: () => widget.onAlternar(i),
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
          Expanded(flex: 3, child: Text('LOTE / CADUCIDAD', style: _s)),
          Expanded(flex: 2, child: Text('EN VEHÍCULO', style: _s)),
          SizedBox(width: 150, child: Text('MOVER', style: _s)),
        ],
      ),
    );
  }
}

class _LoteFila extends StatelessWidget {
  const _LoteFila({required this.item, required this.onCantidad, required this.onAlternar});

  final LoteMovible item;
  final ValueChanged<int> onCantidad;
  final VoidCallback onAlternar;

  @override
  Widget build(BuildContext context) {
    final StockVehiculoEntity l = item.linea;
    final DateTime? cad = item.lote.fechaCaducidad;
    final String? seccion = l.seccion ?? l.categoriaNombre;
    return Opacity(
      opacity: item.caducado ? 0.55 : 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
        child: Row(
          children: <Widget>[
            Checkbox(value: item.incluido, onChanged: item.caducado ? null : (bool? _) => onAlternar()),
            const SizedBox(width: 6),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.productoNombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.gray900),
                  ),
                  if (seccion != null)
                    Text(seccion, style: const TextStyle(fontSize: 11.5, color: AppColors.gray500)),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Lote ${TransferenciaFormato.lote(item.lote.lote)}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    TransferenciaFormato.fecha(cad),
                    style: TextStyle(fontSize: 11.5, color: TransferenciaFormato.caducidadColor(cad)),
                  ),
                ],
              ),
            ),
            Expanded(flex: 2, child: Text('${item.lote.cantidad} uds', style: const TextStyle(fontSize: 13))),
            SizedBox(
              width: 150,
              child: item.caducado
                  ? const TransferenciaBadge(label: 'Caducado', color: AppColors.error)
                  : AlmacenCantidadStepper(
                      value: item.cantidad.toDouble(),
                      max: item.lote.cantidad.toDouble(),
                      onChanged: (double v) => onCantidad(v.toInt()),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SinMaterial extends StatelessWidget {
  const _SinMaterial({required this.matricula});

  final String matricula;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.inventory_2_outlined, size: 48, color: AppColors.info),
          ),
          const SizedBox(height: 16),
          Text(
            '$matricula no tiene material con lotes registrados',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
          const SizedBox(height: 6),
          const Text(
            'No hay nada que se pueda mover desde este vehículo.',
            style: TextStyle(fontSize: 14, color: AppColors.gray600),
          ),
        ],
      ),
    );
  }
}
