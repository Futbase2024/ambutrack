import 'package:ambutrack_web/features/administracion/auditoria/presentation/widgets/historial/registro_historial_tab.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_equipamiento_tab.dart';
import 'package:flutter/material.dart';

/// Alto fijo para los contenidos con scroll propio dentro de la ficha
const double _kAltoLista = 520;

/// Pestaña "Equipamiento": resumen de la dotación con acceso al stock del vehículo
class FichaTabEquipamiento extends StatelessWidget {
  const FichaTabEquipamiento({required this.vehiculoId, required this.onAbrir, super.key});

  final String vehiculoId;
  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: PanelCardHeader(
              title: 'Equipamiento sanitario',
              subtitle: 'Dotación según la plantilla del tipo de vehículo',
            ),
          ),
          SizedBox(height: _kAltoLista, child: VehiculoEquipamientoTab(vehiculoId: vehiculoId, onOpen: onAbrir)),
        ],
      ),
    );
  }
}

/// Pestaña "Historial": cambios auditados del registro del vehículo
class FichaTabHistorial extends StatelessWidget {
  const FichaTabHistorial({required this.vehiculoId, super.key});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: PanelCardHeader(title: 'Historial de cambios', subtitle: 'Quién modificó la ficha y cuándo'),
          ),
          SizedBox(
            height: _kAltoLista,
            child: RegistroHistorialTab(tabla: 'tvehiculos', registroId: vehiculoId),
          ),
        ],
      ),
    );
  }
}
