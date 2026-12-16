import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_elegir_vehiculo.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:flutter/material.dart';

/// Paso 3 de "Mover desde vehículo": a otro vehículo o de vuelta a un almacén
class PasoDestinoMovimiento extends StatelessWidget {
  const PasoDestinoMovimiento({
    required this.destino,
    required this.onDestino,
    required this.vehiculos,
    required this.vehiculoDestino,
    required this.onVehiculo,
    required this.almacenes,
    required this.almacenDestino,
    required this.onAlmacen,
    super.key,
  });

  final DestinoMovimiento destino;
  final ValueChanged<DestinoMovimiento> onDestino;

  /// Vehículos activos sin el de origen
  final List<VehiculoEntity> vehiculos;
  final VehiculoEntity? vehiculoDestino;
  final ValueChanged<VehiculoEntity> onVehiculo;
  final List<AlmacenEntity> almacenes;
  final AlmacenEntity? almacenDestino;
  final ValueChanged<AlmacenEntity> onAlmacen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const TransferenciaSeccion('Destino del material'),
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<DestinoMovimiento>(
            segments: const <ButtonSegment<DestinoMovimiento>>[
              ButtonSegment<DestinoMovimiento>(
                value: DestinoMovimiento.vehiculo,
                icon: Icon(Icons.airport_shuttle_outlined),
                label: Text('Otro vehículo'),
              ),
              ButtonSegment<DestinoMovimiento>(
                value: DestinoMovimiento.almacen,
                icon: Icon(Icons.warehouse_outlined),
                label: Text('Devolver al almacén'),
              ),
            ],
            selected: <DestinoMovimiento>{destino},
            onSelectionChanged: (Set<DestinoMovimiento> s) => onDestino(s.first),
          ),
        ),
        const SizedBox(height: 16),
        if (destino == DestinoMovimiento.vehiculo)
          PasoElegirVehiculo(
            vehiculos: vehiculos,
            seleccionado: vehiculoDestino?.id,
            onVehiculo: onVehiculo,
            aviso: 'El material entra en la dotación del vehículo elegido. Si no lo lleva en su plantilla, '
                'se añade como material extra.',
          )
        else
          _ListaAlmacenes(almacenes: almacenes, seleccionado: almacenDestino?.id, onAlmacen: onAlmacen),
      ],
    );
  }
}

class _ListaAlmacenes extends StatelessWidget {
  const _ListaAlmacenes({required this.almacenes, required this.seleccionado, required this.onAlmacen});

  final List<AlmacenEntity> almacenes;
  final String? seleccionado;
  final ValueChanged<AlmacenEntity> onAlmacen;

  @override
  Widget build(BuildContext context) {
    if (almacenes.isEmpty) {
      return const TransferenciaAviso(
        texto: 'No hay ningún almacén activo al que devolver el material.',
        color: AppColors.warning,
        icon: Icons.warning_amber_rounded,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const TransferenciaAviso(
          texto: 'Las unidades vuelven al stock del almacén con su lote y caducidad, listas para otra entrega.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            for (final AlmacenEntity a in almacenes)
              _AlmacenTile(almacen: a, seleccionado: a.id == seleccionado, onTap: () => onAlmacen(a)),
          ],
        ),
      ],
    );
  }
}

class _AlmacenTile extends StatelessWidget {
  const _AlmacenTile({required this.almacen, required this.seleccionado, required this.onTap});

  final AlmacenEntity almacen;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 290,
      height: 76,
      child: Material(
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
                Icon(Icons.warehouse_outlined, color: seleccionado ? AppColors.primary : AppColors.gray500),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        almacen.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.gray900),
                      ),
                      Text(
                        almacen.tipo.label,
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
      ),
    );
  }
}
