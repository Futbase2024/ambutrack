import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_presentacion.dart';
import 'package:material_ui/material_ui.dart';

/// Cabecera del historial: vehículo, estado actual y botón de registrar
class ItsHistorialCabecera extends StatelessWidget {
  const ItsHistorialCabecera({
    required this.matricula,
    required this.estado,
    required this.onRegistrar,
    required this.onCerrar,
    super.key,
  });

  final String matricula;
  final ItsEstadoVehiculoEntity? estado;

  /// null si el usuario no puede registrar ITS
  final VoidCallback? onRegistrar;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final ItsEstadoVehiculoEntity? e = estado;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.gray200))),
      child: Row(
        children: <Widget>[
          const Icon(Icons.health_and_safety_outlined, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Historial ITS · $matricula',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
                if (e != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: <Widget>[
                        ItsEstadoBadge(estado: e.estado),
                        const SizedBox(width: 8),
                        Text(
                          'Vence ${GestionFormatters.fecha(e.fechaVencimiento)} · '
                          'Intervalo ${e.itsIntervaloMeses} meses',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.gray600),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (onRegistrar != null)
            FilledButton.icon(
              onPressed: onRegistrar,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Registrar ITS'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary, minimumSize: const Size(0, 36)),
            ),
          IconButton(tooltip: 'Cerrar', onPressed: onCerrar, icon: const Icon(Icons.close, color: AppColors.gray500)),
        ],
      ),
    );
  }
}
