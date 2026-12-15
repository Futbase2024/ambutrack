import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dónde se muestra el panel de conductores de turno
enum PosicionPanelRecursos {
  derecha('Panel a la derecha', Icons.view_sidebar_outlined),
  abajo('Panel abajo (vehículos y ocupación)', Icons.view_agenda_outlined),
  oculto('Ocultar panel', Icons.visibility_off_outlined);

  const PosicionPanelRecursos(this.label, this.icon);

  final String label;
  final IconData icon;

  static PosicionPanelRecursos? fromName(String? name) =>
      PosicionPanelRecursos.values.where((PosicionPanelRecursos p) => p.name == name).firstOrNull;
}

/// Cómo ve cada usuario la planificación (se guarda en este navegador):
/// cronograma o mapa, y posición y altura del panel de conductores
class PlanificarVistaPrefs {
  const PlanificarVistaPrefs({
    this.cronograma = false,
    this.mapa = false,
    this.posicionPanel = PosicionPanelRecursos.abajo,
    this.alturaPanel = 220,
  });

  static const String _kCronograma = 'planificar_vista_cronograma';
  static const String _kMapa = 'planificar_vista_mapa';

  static const String _kPanel = 'planificar_panel_posicion';
  static const String _kAltura = 'planificar_panel_altura';

  final bool cronograma;
  final bool mapa;
  final PosicionPanelRecursos posicionPanel;
  final double alturaPanel;

  static Future<PlanificarVistaPrefs> cargar() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    return PlanificarVistaPrefs(
      cronograma: p.getBool(_kCronograma) ?? false,
      mapa: p.getBool(_kMapa) ?? false,
      // Por defecto abajo (vehículos y ocupación), como el programa de tráfico.
      // La preferencia antigua (panel lateral visible u oculto) no se usa.
      posicionPanel: PosicionPanelRecursos.fromName(p.getString(_kPanel)) ?? PosicionPanelRecursos.abajo,
      alturaPanel: p.getDouble(_kAltura) ?? 220,
    );
  }

  PlanificarVistaPrefs conCronograma({required bool value}) {
    _guardar((SharedPreferences p) => p.setBool(_kCronograma, value));
    return _copia(cronograma: value);
  }

  PlanificarVistaPrefs conMapa({required bool value}) {
    _guardar((SharedPreferences p) => p.setBool(_kMapa, value));
    return _copia(mapa: value);
  }

  PlanificarVistaPrefs conPosicionPanel(PosicionPanelRecursos value) {
    _guardar((SharedPreferences p) => p.setString(_kPanel, value.name));
    return _copia(posicionPanel: value);
  }

  PlanificarVistaPrefs conAlturaPanel(double value) {
    _guardar((SharedPreferences p) => p.setDouble(_kAltura, value));
    return _copia(alturaPanel: value);
  }

  PlanificarVistaPrefs _copia({
    bool? cronograma,
    bool? mapa,
    PosicionPanelRecursos? posicionPanel,
    double? alturaPanel,
  }) => PlanificarVistaPrefs(
    cronograma: cronograma ?? this.cronograma,
    mapa: mapa ?? this.mapa,
    posicionPanel: posicionPanel ?? this.posicionPanel,
    alturaPanel: alturaPanel ?? this.alturaPanel,
  );

  static void _guardar(Future<bool> Function(SharedPreferences p) escribir) =>
      unawaited(SharedPreferences.getInstance().then(escribir));
}
