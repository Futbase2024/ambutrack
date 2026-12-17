import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';

@JS('BroadcastChannel')
extension type _BroadcastChannel._(JSObject _) implements JSObject {
  external factory _BroadcastChannel(String nombre);
  external void postMessage(JSAny? mensaje);
  // ignore: always_specify_types (falso positivo del lint con tipos de interop JS)
  external void addEventListener(String tipo, JSFunction f);
  external void close();
}

extension type _MessageEvent._(JSObject _) implements JSObject {
  external JSAny? get data;
}

@JS('window.open')
external JSObject? _abrirVentana(String url, String nombre, String opciones);

/// Lo que la ventana principal le cuenta a la del mapa
class EstadoMapaVentana {
  const EstadoMapaVentana({required this.dia, required this.ids, this.marcados = false});

  final DateTime dia;

  /// Traslados que se ven en la principal con sus filtros (los mismos en el mapa)
  final List<String> ids;

  /// true = [ids] son solo los marcados en la tabla de la principal
  final bool marcados;
}

/// Comunicación entre la planificación y su mapa en otra ventana del navegador
/// (mismo origen) mediante `BroadcastChannel`.
///
/// - La ventana del mapa saluda al abrirse (`hola`) y la principal responde con su estado.
/// - La principal publica el día y los traslados visibles cada vez que cambian.
class MapaVentanaCanal {
  MapaVentanaCanal({this.onHola, this.onEstado}) {
    try {
      _canal = _BroadcastChannel(_nombre)..addEventListener('message', _recibir.toJS);
    } catch (e) {
      debugPrint('🗺️ MapaVentanaCanal: BroadcastChannel no disponible: $e');
    }
  }

  static const String _nombre = 'emertrack_planificar_mapa';
  static const String ruta = '/servicios/planificar/mapa';

  final VoidCallback? onHola;
  final ValueChanged<EstadoMapaVentana>? onEstado;
  _BroadcastChannel? _canal;

  /// Abre (o trae al frente) la ventana del mapa
  static void abrirVentana() {
    final String url = '${Uri.base.removeFragment()}#$ruta';
    _abrirVentana(url, 'emertrack_mapa_planificacion', 'popup,width=1400,height=900');
  }

  void _recibir(JSObject evento) {
    final Object? data = (evento as _MessageEvent).data.dartify();
    if (data is! String) {
      return;
    }
    try {
      final Map<String, dynamic> m = jsonDecode(data) as Map<String, dynamic>;
      switch (m['tipo']) {
        case 'hola':
          onHola?.call();
        case 'estado':
          onEstado?.call(
            EstadoMapaVentana(
              dia: DateTime.parse(m['dia'] as String),
              ids: (m['ids'] as List<dynamic>).cast<String>(),
              marcados: m['marcados'] == true,
            ),
          );
      }
    } catch (e) {
      debugPrint('🗺️ MapaVentanaCanal: mensaje no válido: $e');
    }
  }

  void _enviar(Map<String, Object> m) => _canal?.postMessage(jsonEncode(m).toJS);

  void saludar() => _enviar(<String, Object>{'tipo': 'hola'});

  void publicar(EstadoMapaVentana e) => _enviar(<String, Object>{
    'tipo': 'estado',
    'dia': DateTime(e.dia.year, e.dia.month, e.dia.day).toIso8601String(),
    'ids': e.ids,
    'marcados': e.marcados,
  });

  void cerrar() {
    _canal?.close();
    _canal = null;
  }
}

/// Lado de la ventana principal: publica solo cuando hay ventana de mapa y algo cambió
class PublicadorMapaVentana {
  /// [onRepublicar]: la página debe reconstruirse para volver a publicar (p. ej. `setState`)
  PublicadorMapaVentana({required this.onRepublicar}) {
    _canal = MapaVentanaCanal(onHola: _alSaludar);
  }

  final VoidCallback onRepublicar;
  late final MapaVentanaCanal _canal;
  bool _hayVentana = false;
  EstadoMapaVentana? _ultimo;

  bool get hayVentana => _hayVentana;

  void abrir() {
    _hayVentana = true;
    MapaVentanaCanal.abrirVentana();
  }

  /// Ventana del mapa recién abierta (o recargada): se le reenvía el estado
  void _alSaludar() {
    _hayVentana = true;
    _ultimo = null;
    onRepublicar();
  }

  /// Se llama en cada construcción; solo envía si cambió el día o los traslados
  void publicar(DateTime dia, List<String> Function() ids, {bool marcados = false}) {
    if (!_hayVentana) {
      return;
    }
    final EstadoMapaVentana nuevo = EstadoMapaVentana(
      dia: DateTime(dia.year, dia.month, dia.day),
      ids: ids(),
      marcados: marcados,
    );
    final EstadoMapaVentana? viejo = _ultimo;
    _ultimo = nuevo;
    if (viejo == null || viejo.dia != DateTime(dia.year, dia.month, dia.day) || !listEquals(viejo.ids, nuevo.ids) ||
        viejo.marcados != nuevo.marcados) {
      _canal.publicar(nuevo);
    }
  }

  void cerrar() => _canal.cerrar();
}
