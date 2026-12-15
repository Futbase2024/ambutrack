import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_entrada.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/consulta/orden_repuestos_readonly_tab.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/consulta/taller_consulta_common.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/historial/historial_columns.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/historial/historial_orden_tabs.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/historial/historial_otros_tabs.dart';
import 'package:material_ui/material_ui.dart';

/// Ruta y nombre de la pantalla de gestión de cada tipo de entrada
({String ruta, String pantalla}) historialDestino(HistorialTipo tipo) {
  switch (tipo) {
    case HistorialTipo.reparacion:
      return (ruta: '/taller/ordenes-reparacion', pantalla: 'órdenes de reparación');
    case HistorialTipo.mantenimiento:
      return (ruta: '/flota/mantenimiento-preventivo', pantalla: 'mantenimiento preventivo');
    case HistorialTipo.itv:
      return (ruta: '/flota/itv-revisiones', pantalla: 'ITV y revisiones');
  }
}

/// Ficha lateral (solo lectura) de una entrada del historial
class HistorialDetailPanel extends StatelessWidget {
  const HistorialDetailPanel({required this.entrada, required this.onNavegar, super.key});

  final HistorialEntrada? entrada;
  final ValueChanged<String> onNavegar;

  @override
  Widget build(BuildContext context) {
    final HistorialEntrada? e = entrada;
    if (e == null) {
      return const GestionDetailEmpty(message: 'Selecciona una entrada para ver su ficha');
    }
    final ({String ruta, String pantalla}) destino = historialDestino(e.tipo);
    return GestionDetailPanel(
      key: ValueKey<String>(e.id),
      title: e.referencia == null ? e.tipo.displayName : '${e.tipo.displayName} ${e.referencia}',
      badges: <Widget>[
        GestionDotLabel(label: e.tipo.displayName, color: historialTipoColor(e.tipo)),
        GestionDotLabel(
          label: e.estadoTexto,
          color: e.situacion == HistorialSituacion.anulada ? AppColors.inactive : AppColors.success,
        ),
      ],
      tabs: _tabs(e),
      actions: <Widget>[
        TallerDetailNavButton(
          label: 'Ver en ${destino.pantalla}',
          tooltip: 'Abrir la pantalla de ${destino.pantalla}',
          onPressed: () => onNavegar(destino.ruta),
        ),
      ],
    );
  }

  List<GestionDetailTab> _tabs(HistorialEntrada e) {
    final OrdenReparacionEntity? orden = e.orden;
    final MantenimientoEntity? mantenimiento = e.mantenimiento;
    final ItvRevisionEntity? itv = e.itv;
    if (orden != null) {
      return <GestionDetailTab>[
        GestionDetailTab(
          label: 'General',
          child: HistorialOrdenGeneralTab(orden: orden, dias: e.dias),
        ),
        GestionDetailTab(
          label: 'Costes',
          child: HistorialOrdenCostesTab(orden: orden),
        ),
        GestionDetailTab(
          label: 'Repuestos',
          child: OrdenRepuestosReadonlyTab(ordenId: orden.id),
        ),
      ];
    }
    if (mantenimiento != null) {
      return <GestionDetailTab>[
        GestionDetailTab(
          label: 'General',
          child: HistorialMantenimientoTab(mantenimiento: mantenimiento, entrada: e),
        ),
      ];
    }
    return <GestionDetailTab>[
      GestionDetailTab(
        label: 'General',
        child: HistorialItvTab(itv: itv!, entrada: e),
      ),
    ];
  }
}
