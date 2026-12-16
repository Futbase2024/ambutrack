import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:flutter/material.dart';

/// Elección de un vehículo activo con buscador (reposición completa y movimientos entre vehículos)
class PasoElegirVehiculo extends StatefulWidget {
  const PasoElegirVehiculo({
    required this.vehiculos,
    required this.seleccionado,
    required this.onVehiculo,
    this.aviso = _avisoReponer,
    super.key,
  });

  static const String _avisoReponer =
      'Elige el vehículo. En el siguiente paso verás todo lo que le falta para completar su dotación '
      'y se propondrá reponerlo desde el almacén con los lotes que antes caducan (FEFO).';

  final List<VehiculoEntity> vehiculos;
  final String? seleccionado;
  final ValueChanged<VehiculoEntity> onVehiculo;

  /// Texto explicativo sobre la lista (null para no mostrarlo)
  final String? aviso;

  @override
  State<PasoElegirVehiculo> createState() => _PasoElegirVehiculoState();
}

class _PasoElegirVehiculoState extends State<PasoElegirVehiculo> {
  String _query = '';

  List<VehiculoEntity> get _visibles {
    final String q = _query.trim().toLowerCase();
    if (q.isEmpty) {
      return widget.vehiculos;
    }
    return widget.vehiculos
        .where((VehiculoEntity v) => '${v.matricula} ${v.marca} ${v.modelo}'.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final List<VehiculoEntity> visibles = _visibles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.aviso != null) ...<Widget>[
          TransferenciaAviso(texto: widget.aviso!),
          const SizedBox(height: 16),
        ],
        SizedBox(
          width: 320,
          child: TextField(
            autofocus: true,
            onChanged: (String v) => setState(() => _query = v),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Buscar matrícula, marca o modelo',
              prefixIcon: const Icon(Icons.search, size: 18),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TransferenciaSeccion('Vehículos activos', trailing: Text('${visibles.length}')),
        if (visibles.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Text('Ningún vehículo coincide con la búsqueda',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.gray500)),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 290,
              mainAxisExtent: 76,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: visibles.length,
            itemBuilder: (BuildContext _, int i) => _VehiculoTile(
              vehiculo: visibles[i],
              seleccionado: visibles[i].id == widget.seleccionado,
              onTap: () => widget.onVehiculo(visibles[i]),
            ),
          ),
      ],
    );
  }
}

class _VehiculoTile extends StatelessWidget {
  const _VehiculoTile({required this.vehiculo, required this.seleccionado, required this.onTap});

  final VehiculoEntity vehiculo;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String tipo = <String?>[vehiculo.clasificacion, vehiculo.tipoVehiculo]
        .whereType<String>()
        .where((String s) => s.trim().isNotEmpty)
        .join(' · ');
    return Material(
      color: seleccionado ? AppColors.primary.withValues(alpha: 0.06) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: seleccionado ? AppColors.primary : AppColors.outline, width: seleccionado ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.airport_shuttle_outlined,
                color: seleccionado ? AppColors.primary : AppColors.gray500,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vehiculo.matricula,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.gray900),
                    ),
                    Text(
                      tipo.isEmpty ? '${vehiculo.marca} ${vehiculo.modelo}' : tipo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.gray500),
                    ),
                  ],
                ),
              ),
              if (seleccionado) const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
