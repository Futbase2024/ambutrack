import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/theme/app_colors.dart';

/// Cómo viaja el paciente (columna `modo_traslado`, heredada del servicio)
class ModoTraslado {
  const ModoTraslado._(this.valor, this.texto, this.icon, this.color);

  final String valor;
  final String texto;
  final IconData icon;
  final Color color;

  static const ModoTraslado sentado =
      ModoTraslado._('sentado', 'Sentado', Icons.event_seat, AppColors.info);
  static const ModoTraslado sillaRuedas =
      ModoTraslado._('silla_ruedas', 'Silla de ruedas', Icons.accessible, AppColors.warning);
  static const ModoTraslado sillaElectrica =
      ModoTraslado._('silla_electrica', 'Silla eléctrica', Icons.accessible_forward, AppColors.secondary);
  static const ModoTraslado camilla =
      ModoTraslado._('camilla', 'Camilla', Icons.airline_seat_flat, AppColors.emergency);
  static const ModoTraslado camillaPalas =
      ModoTraslado._('camilla_palas', 'Camilla de palas', Icons.airline_seat_flat_angled, AppColors.highPriority);
  static const ModoTraslado otros = ModoTraslado._('otros', 'Otros', Icons.help_outline, AppColors.gray600);

  static const List<ModoTraslado> todos = <ModoTraslado>[
    sentado,
    sillaRuedas,
    sillaElectrica,
    camilla,
    camillaPalas,
    otros,
  ];

  /// Modo del traslado; si falta (datos antiguos) se deduce de los booleanos
  static ModoTraslado de(TrasladoEntity t) {
    for (final ModoTraslado m in todos) {
      if (m.valor == t.modoTraslado) return m;
    }
    if (t.requiereCamilla ?? false) return camilla;
    if (t.requiereSillaRuedas ?? false) return sillaRuedas;
    return sentado;
  }

  /// Sentado no necesita equipamiento: no se pinta icono en la tarjeta
  bool get esEspecial => this != sentado;
}

/// Textos de acompañantes y ayuda
class TrasladoMovilidad {
  const TrasladoMovilidad._();

  /// Nº de acompañantes; si falta el número pero está marcado, al menos 1
  static int acompanantes(TrasladoEntity t) {
    if (t.numAcompanantes > 0) return t.numAcompanantes;
    return (t.requiereAcompanante ?? false) ? 1 : 0;
  }

  /// "Sin acompañante" / "1 acompañante" / "2 acompañantes"
  static String textoAcompanantes(TrasladoEntity t) => ModoTrasladoTextos.acompanantes(acompanantes(t));

  static String textoAyuda(TrasladoEntity t) =>
      (t.requiereAyuda ?? false) ? 'Sí, necesita ayuda (ayudante)' : 'No';
}
