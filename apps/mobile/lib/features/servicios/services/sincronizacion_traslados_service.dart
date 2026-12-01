import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/services/cola_offline_service.dart';
import '../domain/repositories/traslados_repository.dart';

/// Reenvía los cambios de estado guardados sin conexión
///
/// Intenta sincronizar:
/// - al arrancar,
/// - al volver la app a primer plano,
/// - cada [_intervalo] mientras haya pendientes,
/// - y bajo demanda ([sincronizarAhora], botón "Enviar" del banner).
class SincronizacionTrasladosService with WidgetsBindingObserver {
  SincronizacionTrasladosService({
    required TrasladosRepository repository,
    required ColaOfflineService cola,
  })  : _repository = repository,
        _cola = cola;

  static const Duration _intervalo = Duration(seconds: 30);

  final TrasladosRepository _repository;
  final ColaOfflineService _cola;
  Timer? _timer;
  bool _iniciado = false;

  void iniciar() {
    if (_iniciado) return;
    _iniciado = true;
    WidgetsBinding.instance.addObserver(this);
    _cola.addListener(_programar);
    _programar();
    unawaited(sincronizarAhora());
  }

  Future<int> sincronizarAhora() async {
    if (_repository.cambiosPendientes == 0) return 0;
    try {
      return await _repository.sincronizarPendientes();
    } catch (e) {
      debugPrint('⚠️ [SincronizacionTraslados] Error al sincronizar: $e');
      return 0;
    } finally {
      _programar();
    }
  }

  /// Mantiene el timer activo solo mientras haya pendientes
  void _programar() {
    final bool hayPendientes = _repository.cambiosPendientes > 0;
    if (hayPendientes && _timer == null) {
      _timer = Timer.periodic(_intervalo, (_) => sincronizarAhora());
    } else if (!hayPendientes) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(sincronizarAhora());
  }

  void dispose() {
    _timer?.cancel();
    _cola.removeListener(_programar);
    WidgetsBinding.instance.removeObserver(this);
  }
}
