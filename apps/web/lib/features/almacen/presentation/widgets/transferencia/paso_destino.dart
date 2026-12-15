import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/vehiculo_destino_card.dart';
import 'package:material_ui/material_ui.dart';

/// Filtro rápido de destinos
enum FiltroDestino { todos, necesitan, loLlevan }

/// Paso 2: elegir el vehículo destino viendo su situación para el producto
class PasoDestino extends StatefulWidget {
  const PasoDestino({
    required this.destinos,
    required this.seleccionado,
    required this.onDestino,
    super.key,
  });

  final List<DestinoVehiculo> destinos;
  final String? seleccionado;
  final ValueChanged<DestinoVehiculo> onDestino;

  @override
  State<PasoDestino> createState() => _PasoDestinoState();
}

class _PasoDestinoState extends State<PasoDestino> {
  String _query = '';
  FiltroDestino _filtro = FiltroDestino.todos;

  List<DestinoVehiculo> get _visibles {
    final String q = _query.trim().toLowerCase();
    return widget.destinos.where((DestinoVehiculo d) {
      final bool texto = q.isEmpty ||
          d.vehiculo.matricula.toLowerCase().contains(q) ||
          (d.vehiculo.alias?.toLowerCase().contains(q) ?? false);
      switch (_filtro) {
        case FiltroDestino.todos:
          return texto;
        case FiltroDestino.necesitan:
          return texto && d.faltan > 0;
        case FiltroDestino.loLlevan:
          return texto && d.llevaProducto;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final int necesitan = widget.destinos.where((DestinoVehiculo d) => d.faltan > 0).length;
    final List<DestinoVehiculo> visibles = _visibles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            SizedBox(
              width: 260,
              child: TextField(
                onChanged: (String v) => setState(() => _query = v),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Buscar matrícula',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            for (final FiltroDestino f in FiltroDestino.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(_label(f, necesitan)),
                  selected: _filtro == f,
                  onSelected: (_) => setState(() => _filtro = f),
                  selectedColor: AppColors.primary.withValues(alpha: 0.12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (necesitan > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: TransferenciaAviso(
              texto: '$necesitan ${necesitan == 1 ? 'vehículo necesita' : 'vehículos necesitan'} este producto. '
                  'Aparecen primero; al elegir uno se propone la cantidad que le falta.',
            ),
          ),
        if (visibles.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text('Ningún vehículo coincide con la búsqueda', style: TextStyle(color: AppColors.gray500)),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 290,
              mainAxisExtent: 148,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: visibles.length,
            itemBuilder: (BuildContext context, int i) => VehiculoDestinoCard(
              destino: visibles[i],
              seleccionado: visibles[i].vehiculo.id == widget.seleccionado,
              onTap: () => widget.onDestino(visibles[i]),
            ),
          ),
      ],
    );
  }

  String _label(FiltroDestino f, int necesitan) {
    switch (f) {
      case FiltroDestino.todos:
        return 'Todos (${widget.destinos.length})';
      case FiltroDestino.necesitan:
        return 'Les falta ($necesitan)';
      case FiltroDestino.loLlevan:
        return 'Lo llevan';
    }
  }
}
