import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta de un vehículo destino con su situación para el producto a transferir
class VehiculoDestinoCard extends StatelessWidget {
  const VehiculoDestinoCard({
    required this.destino,
    required this.seleccionado,
    required this.onTap,
    super.key,
  });

  final DestinoVehiculo destino;
  final bool seleccionado;
  final VoidCallback onTap;

  Color get _estadoColor {
    if (!destino.llevaProducto || destino.requerido <= 0) {
      return AppColors.gray400;
    }
    if (destino.completo) {
      return AppColors.success;
    }
    return destino.actual == 0 ? AppColors.error : AppColors.warning;
  }

  @override
  Widget build(BuildContext context) {
    final DestinoVehiculo d = destino;
    return Material(
      color: seleccionado ? AppColors.primary.withValues(alpha: 0.05) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: seleccionado ? AppColors.primary : AppColors.outline, width: seleccionado ? 1.8 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _Cabecera(destino: d, seleccionado: seleccionado),
              const SizedBox(height: 12),
              _Situacion(destino: d, color: _estadoColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.destino, required this.seleccionado});

  final DestinoVehiculo destino;
  final bool seleccionado;

  @override
  Widget build(BuildContext context) {
    final String tipo = <String?>[destino.vehiculo.clasificacion, destino.vehiculo.tipoVehiculo]
        .whereType<String>()
        .where((String s) => s.isNotEmpty)
        .join(' · ');
    return Row(
      children: <Widget>[
        Icon(Icons.airport_shuttle_outlined, size: 20, color: seleccionado ? AppColors.primary : AppColors.gray600),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                destino.vehiculo.matricula,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.gray900),
              ),
              Text(
                tipo.isEmpty ? '${destino.vehiculo.marca} ${destino.vehiculo.modelo}' : tipo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: AppColors.gray500),
              ),
            ],
          ),
        ),
        if (seleccionado) const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
      ],
    );
  }
}

class _Situacion extends StatelessWidget {
  const _Situacion({required this.destino, required this.color});

  final DestinoVehiculo destino;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final DestinoVehiculo d = destino;
    if (!d.llevaProducto) {
      return const Text(
        'No lo lleva en su dotación: se añadirá como extra',
        style: TextStyle(fontSize: 12, color: AppColors.gray500, height: 1.3),
      );
    }
    final double? progreso = d.progreso;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              d.requerido > 0 ? 'Tiene ${d.actual} de ${d.requerido}' : 'Tiene ${d.actual}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray800),
            ),
            const Spacer(),
            if (d.faltan > 0)
              TransferenciaBadge(label: 'Faltan ${d.faltan}', color: color)
            else if (d.completo)
              const TransferenciaBadge(label: 'Completo', color: AppColors.success, icon: Icons.check),
          ],
        ),
        if (progreso != null) ...<Widget>[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progreso,
              minHeight: 6,
              color: color,
              backgroundColor: AppColors.gray100,
            ),
          ),
        ],
        if (d.avisoCaducidad) ...<Widget>[
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Icon(Icons.schedule, size: 14, color: AppColors.warning),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Lleva un lote que caduca el ${TransferenciaFormato.fecha(d.linea?.fechaCaducidad)}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.warning),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
