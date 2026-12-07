import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../utils/error_mapper.dart';
import 'cola_offline_service.dart';

/// Sabe reenviar un tipo de operación guardada en la cola offline
abstract class ProcesadorOffline {
  /// Tipo de [OperacionPendiente] que atiende (ej: `fichaje`)
  String get tipo;

  /// Envía la operación al servidor. Debe lanzar la excepción original si falla.
  Future<void> enviar(Map<String, dynamic> payload);
}

/// Envía en segundo plano las altas guardadas sin conexión (fichajes,
/// checklists, incidencias…). Los cambios de estado de traslados tienen su
/// propio servicio (`SincronizacionTrasladosService`).
///
/// Reglas:
/// - Orden FIFO; se detiene en el primer error de red.
/// - Clave duplicada (23505) = el envío anterior llegó: se da por enviada.
/// - Otros errores: se reintenta hasta [maxIntentos] y luego se descarta.
///
/// Intenta sincronizar al arrancar, al volver a primer plano, cada
/// [_intervalo] mientras haya pendientes y bajo demanda.
class SincronizacionOfflineService with WidgetsBindingObserver {
  SincronizacionOfflineService({required ColaOfflineService cola, List<ProcesadorOffline>? procesadores})
      : _cola = cola {
    procesadores?.forEach(registrar);
  }

  static const Duration _intervalo = Duration(seconds: 30);
  static const int maxIntentos = 3;

  final ColaOfflineService _cola;
  final Map<String, ProcesadorOffline> _procesadores = <String, ProcesadorOffline>{};
  Timer? _timer;
  bool _iniciado = false;
  bool _sincronizando = false;

  void registrar(ProcesadorOffline procesador) => _procesadores[procesador.tipo] = procesador;

  /// Operaciones pendientes de los tipos que atiende este servicio
  List<OperacionPendiente> get _pendientes =>
      _cola.pendientes.where((OperacionPendiente op) => _procesadores.containsKey(op.tipo)).toList();

  int pendientesDe(String tipo, {String? clave}) => _cola.pendientes
      .where((OperacionPendiente op) => op.tipo == tipo && (clave == null || op.clave == clave))
      .length;

  List<OperacionPendiente> operacionesDe(String tipo) => _cola.pendientesDeTipo(tipo);

  /// Envía [enviar] ya; si no hay red (o ya hay pendientes de esa [clave], para
  /// no desordenar) la guarda en la cola. Devuelve true si quedó en la cola.
  Future<bool> enviarOEncolar({
    required String tipo,
    required String clave,
    required Map<String, dynamic> payload,
    required Future<void> Function() enviar,
    DateTime? creadaEn,
  }) async {
    if (_cola.tienePendientesPara(tipo, clave)) {
      await _encolar(tipo, clave, payload, creadaEn);
      return true;
    }
    try {
      await enviar();
      return false;
    } catch (e) {
      if (!ErrorMapper.esErrorDeRed(e)) {
        rethrow;
      }
      debugPrint('📴 [SincronizacionOffline] Sin red: $tipo guardado en el dispositivo');
      await _encolar(tipo, clave, payload, creadaEn);
      return true;
    }
  }

  Future<void> _encolar(String tipo, String clave, Map<String, dynamic> payload, DateTime? creadaEn) {
    return _cola.encolar(OperacionPendiente(
      id: const Uuid().v4(),
      tipo: tipo,
      clave: clave,
      payload: payload,
      creadaEn: creadaEn ?? DateTime.now(),
    ));
  }

  void iniciar() {
    if (_iniciado) {
      return;
    }
    _iniciado = true;
    WidgetsBinding.instance.addObserver(this);
    _cola.addListener(_programar);
    _programar();
    unawaited(sincronizarAhora());
  }

  /// Envía la cola en orden. Devuelve cuántas operaciones salieron de la cola.
  Future<int> sincronizarAhora() async {
    if (_sincronizando || _pendientes.isEmpty) {
      return 0;
    }
    _sincronizando = true;
    int enviadas = 0;
    try {
      for (final OperacionPendiente op in _pendientes) {
        final bool continuar = await _enviar(op);
        if (!continuar) {
          break;
        }
        enviadas++;
      }
    } finally {
      _sincronizando = false;
      _programar();
    }
    if (enviadas > 0) {
      debugPrint('✅ [SincronizacionOffline] $enviadas operaciones sincronizadas');
    }
    return enviadas;
  }

  /// Devuelve false si hay que parar (sin red)
  Future<bool> _enviar(OperacionPendiente op) async {
    try {
      await _procesadores[op.tipo]!.enviar(op.payload);
      await _cola.eliminar(op.id);
      return true;
    } catch (e) {
      if (ErrorMapper.esErrorDeRed(e)) {
        return false;
      }
      if (esDuplicado(e)) {
        debugPrint('ℹ️ [SincronizacionOffline] ${op.tipo} ya estaba en el servidor');
        await _cola.eliminar(op.id);
        return true;
      }
      if (op.intentos + 1 >= maxIntentos) {
        debugPrint('❌ [SincronizacionOffline] ${op.tipo} descartado tras $maxIntentos intentos: $e');
        await _cola.eliminar(op.id);
      } else {
        await _cola.registrarIntento(op, e.toString());
      }
      return true;
    }
  }

  /// Clave primaria repetida: el alta ya se hizo en un envío anterior
  static bool esDuplicado(Object e) => e is PostgrestException && e.code == '23505';

  void _programar() {
    final bool hay = _pendientes.isNotEmpty;
    if (hay && _timer == null) {
      _timer = Timer.periodic(_intervalo, (_) => sincronizarAhora());
    } else if (!hay) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(sincronizarAhora());
    }
  }

  void dispose() {
    _timer?.cancel();
    _cola.removeListener(_programar);
    WidgetsBinding.instance.removeObserver(this);
  }
}
