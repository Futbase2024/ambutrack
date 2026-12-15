import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_event.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alerta_presentacion.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alertas_detail_tab.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/consulta/taller_consulta_common.dart';
import 'package:material_ui/material_ui.dart';

/// Ficha lateral de la alerta seleccionada: detalle, gestión y acciones
class AlertasDetailPanel extends StatelessWidget {
  const AlertasDetailPanel({required this.alerta, required this.onAbrir, required this.onAccion, super.key});

  final AlertaMantenimientoEntity? alerta;
  final ValueChanged<AlertaMantenimientoEntity> onAbrir;
  final void Function(AlertaMantenimientoEntity alerta, AccionAlertaMantenimiento accion) onAccion;

  @override
  Widget build(BuildContext context) {
    final AlertaMantenimientoEntity? a = alerta;
    if (a == null) {
      return const GestionDetailEmpty(message: 'Selecciona una alerta para ver su detalle');
    }
    final bool pendiente = a.estado == EstadoAlertaMantenimiento.activa;
    final bool gestionada =
        a.estado == EstadoAlertaMantenimiento.vista || a.estado == EstadoAlertaMantenimiento.pospuesta;
    return GestionDetailPanel(
      key: ValueKey<String>(a.id),
      title: a.vehiculoMatricula == null ? a.tipo.displayName : '${a.tipo.displayName} · ${a.vehiculoMatricula}',
      badges: <Widget>[
        GestionDotLabel(label: a.severidad.displayName, color: severidadAlertaColor(a.severidad)),
        GestionDotLabel(label: a.estado.displayName, color: estadoAlertaColor(a.estado)),
        GestionDotLabel(label: a.diasTexto, color: severidadAlertaColor(a.severidad)),
      ],
      tabs: <GestionDetailTab>[
        GestionDetailTab(
          label: 'Detalle',
          child: AlertasDetailTab(alerta: a),
        ),
      ],
      actions: <Widget>[
        if (pendiente)
          TallerDetailNavButton(
            label: 'Marcar vista',
            icon: Icons.visibility_outlined,
            tooltip: 'Deja de estar pendiente; volverá a pendiente si empeora',
            onPressed: () => onAccion(a, AccionAlertaMantenimiento.marcarVista),
          ),
        if (a.abierta)
          TallerDetailNavButton(
            label: 'Posponer',
            icon: Icons.snooze_outlined,
            tooltip: 'Ocultar hasta una fecha (vuelve antes si pasa a crítica)',
            onPressed: () => onAccion(a, AccionAlertaMantenimiento.posponer),
          ),
        if (gestionada)
          TallerDetailNavButton(
            label: 'Reactivar',
            icon: Icons.restore,
            tooltip: 'Volver a dejarla pendiente',
            onPressed: () => onAccion(a, AccionAlertaMantenimiento.reactivar),
          ),
        TallerDetailNavButton(
          label: (a.nota ?? '').isEmpty ? 'Añadir nota' : 'Editar nota',
          icon: Icons.sticky_note_2_outlined,
          onPressed: () => onAccion(a, AccionAlertaMantenimiento.nota),
        ),
        TallerDetailNavButton(
          label: 'Abrir ${a.tipo.pantalla}',
          tooltip: 'Ir a la pantalla de ${a.tipo.pantalla}',
          onPressed: () => onAbrir(a),
        ),
      ],
    );
  }
}
