import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Acciones de la jornada: contacto, notificación y reasignación
class JornadaPie extends StatelessWidget {
  const JornadaPie({
    required this.telefono,
    required this.onCopiarTelefono,
    required this.onNotificar,
    required this.onImprimir,
    required this.sinEmpezar,
    required this.onRutaCompartida,
    required this.reasignables,
    required this.onReasignar,
    required this.onCerrar,
    super.key,
  });

  /// null = sin teléfono
  final String? telefono;
  final VoidCallback onCopiarTelefono;

  /// null = el conductor no tiene usuario en la app (o aún se está cargando)
  final VoidCallback? onNotificar;

  /// Informe PDF de los trayectos del día
  final VoidCallback onImprimir;

  /// Traslados que aún no han empezado (la ruta compartida necesita al menos 2)
  final int sinEmpezar;
  final VoidCallback onRutaCompartida;

  /// Traslados que se pueden pasar a otro conductor
  final int reasignables;
  final VoidCallback onReasignar;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        children: <Widget>[
          OutlinedButton.icon(
            onPressed: telefono == null ? null : onCopiarTelefono,
            icon: const Icon(Icons.phone_outlined, size: 18),
            label: Text(telefono == null ? 'Sin teléfono' : 'Copiar $telefono'),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: onNotificar == null ? 'El conductor no tiene usuario en la app' : 'Enviar un push a su móvil',
            child: OutlinedButton.icon(
              onPressed: onNotificar,
              icon: const Icon(Icons.send_to_mobile_outlined, size: 18),
              label: const Text('Notificar al móvil'),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onImprimir,
            icon: const Icon(Icons.print_outlined, size: 18),
            label: const Text('Imprimir trayectos'),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: sinEmpezar < 2
                ? 'Hacen falta al menos 2 traslados sin empezar'
                : 'Orden de paradas para llevar a varios pacientes a la vez',
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary),
              onPressed: sinEmpezar < 2 ? null : onRutaCompartida,
              icon: const Icon(Icons.alt_route, size: 18),
              label: const Text('Ruta compartida'),
            ),
          ),
          const Spacer(),
          Tooltip(
            message: 'Pasa a otro conductor los traslados que aún no han empezado',
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.warning),
              onPressed: reasignables == 0 ? null : onReasignar,
              icon: const Icon(Icons.swap_horiz, size: 18),
              label: Text('Reasignar pendientes ($reasignables)'),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(onPressed: onCerrar, child: const Text('Cerrar')),
        ],
      ),
    );
  }
}
