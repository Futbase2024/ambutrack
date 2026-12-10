/// Registro de avisos de traslado asignado/desasignado ya mostrados.
///
/// El mismo cambio llega por dos vías: la notificación (diálogo global de la app) y el
/// TrasladosBloc de Servicios (Realtime de eventos). Cualquiera de las dos puede perderse
/// en un corte de red, así que ambas intentan mostrarlo y solo sale la primera que llega.
abstract final class AvisosTrasladoEnPantalla {
  /// Margen en el que un segundo aviso del mismo traslado se considera duplicado
  static const Duration _ventana = Duration(minutes: 1);

  static final Map<String, DateTime> _mostrados = <String, DateTime>{};

  /// true si este aviso (traslado + asignado/desasignado) no se ha mostrado aún.
  /// Al devolver true lo marca como mostrado.
  static bool primeraVez(String trasladoId, {required bool asignado}) {
    final DateTime ahora = DateTime.now();
    _mostrados.removeWhere((_, DateTime cuando) => ahora.difference(cuando) > _ventana);

    final String clave = '${asignado ? 'A' : 'D'}:$trasladoId';
    if (_mostrados.containsKey(clave)) {
      return false;
    }
    _mostrados[clave] = ahora;
    return true;
  }
}
