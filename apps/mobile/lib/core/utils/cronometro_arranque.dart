import 'dart:async';

import 'package:flutter/foundation.dart';

/// Diagnóstico de tiempos de arranque y login: escribe en el log
/// `⏱️ [Arranque] +X ms | login +Y ms → paso`.
abstract final class CronometroArranque {
  static final Stopwatch _desdeArranque = Stopwatch();
  static final Stopwatch _desdeLogin = Stopwatch();
  static final Set<String> _yaMarcados = <String>{};
  static Timer? _vigia;
  static const Duration _tic = Duration(milliseconds: 200);

  /// Llamar al principio de `main()`
  static void iniciarArranque() {
    _desdeArranque
      ..reset()
      ..start();
    _vigilarBloqueos();
  }

  /// Avisa si el hilo de Dart se queda bloqueado (el temporizador llega tarde)
  static void _vigilarBloqueos() {
    _vigia?.cancel();
    int ultimo = _desdeArranque.elapsedMilliseconds;
    _vigia = Timer.periodic(_tic, (_) {
      final int ahora = _desdeArranque.elapsedMilliseconds;
      final int retraso = ahora - ultimo - _tic.inMilliseconds;
      ultimo = ahora;
      if (retraso > 300) {
        marca('🧊 Hilo de Dart BLOQUEADO $retraso ms');
      }
    });
  }

  /// Llamar al pulsar "Entrar"; reinicia también las marcas únicas
  static void iniciarLogin() {
    _desdeLogin
      ..reset()
      ..start();
    _yaMarcados.clear();
    marca('Login pulsado');
  }

  static void marca(String paso) {
    final String login = _desdeLogin.isRunning ? ' | login +${_desdeLogin.elapsedMilliseconds} ms' : '';
    debugPrint('⏱️ [Arranque] +${_desdeArranque.elapsedMilliseconds} ms$login → $paso');
  }

  /// Igual que [marca], pero solo la primera vez (seguro dentro de `build`)
  static void marcaUnaVez(String paso) {
    if (_yaMarcados.add(paso)) {
      marca(paso);
    }
  }
}
