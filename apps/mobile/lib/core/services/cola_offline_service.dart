import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Operación guardada localmente para enviarla cuando vuelva la conexión
@immutable
class OperacionPendiente {
  const OperacionPendiente({
    required this.id,
    required this.tipo,
    required this.clave,
    required this.payload,
    required this.creadaEn,
    this.intentos = 0,
    this.ultimoError,
  });

  factory OperacionPendiente.fromJson(Map<String, dynamic> json) {
    return OperacionPendiente(
      id: json['id'] as String,
      tipo: json['tipo'] as String,
      clave: json['clave'] as String,
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      creadaEn: DateTime.parse(json['creada_en'] as String),
      intentos: json['intentos'] as int? ?? 0,
      ultimoError: json['ultimo_error'] as String?,
    );
  }

  /// Identificador único de la operación
  final String id;

  /// Tipo de operación (ej: `cambio_estado_traslado`)
  final String tipo;

  /// Entidad afectada (ej: id del traslado). Garantiza el orden por entidad.
  final String clave;

  final Map<String, dynamic> payload;
  final DateTime creadaEn;
  final int intentos;
  final String? ultimoError;

  OperacionPendiente conIntento(String error) {
    return OperacionPendiente(
      id: id,
      tipo: tipo,
      clave: clave,
      payload: payload,
      creadaEn: creadaEn,
      intentos: intentos + 1,
      ultimoError: error,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'tipo': tipo,
        'clave': clave,
        'payload': payload,
        'creada_en': creadaEn.toIso8601String(),
        'intentos': intentos,
        'ultimo_error': ultimoError,
      };
}

/// Cola persistente (Hive) de operaciones pendientes de enviar a Supabase
///
/// Es genérica: cada feature define su `tipo` y su forma de reenviarla.
/// Notifica a los listeners cuando cambia el número de pendientes (banner UI).
class ColaOfflineService extends ChangeNotifier {
  ColaOfflineService({Box<String>? box}) : _box = box;

  static const String nombreBox = 'cola_offline';

  Box<String>? _box;

  Future<void> init() async {
    if (_box != null) return;
    try {
      _box = await Hive.openBox<String>(nombreBox);
      debugPrint('✅ [ColaOffline] $total operaciones pendientes al arrancar');
    } catch (e) {
      debugPrint('❌ [ColaOffline] No se pudo abrir la cola: $e');
    }
  }

  /// Operaciones ordenadas por fecha de creación (FIFO)
  List<OperacionPendiente> get pendientes {
    final Box<String>? box = _box;
    if (box == null) return const <OperacionPendiente>[];
    final List<OperacionPendiente> lista = box.values
        .map((String raw) => OperacionPendiente.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .toList()
      ..sort((OperacionPendiente a, OperacionPendiente b) => a.creadaEn.compareTo(b.creadaEn));
    return lista;
  }

  int get total => _box?.length ?? 0;

  bool get tienePendientes => total > 0;

  List<OperacionPendiente> pendientesDeTipo(String tipo) =>
      pendientes.where((OperacionPendiente op) => op.tipo == tipo).toList();

  /// Hay operaciones en cola para esa entidad (hay que respetar el orden)
  bool tienePendientesPara(String tipo, String clave) =>
      pendientes.any((OperacionPendiente op) => op.tipo == tipo && op.clave == clave);

  Future<void> encolar(OperacionPendiente operacion) async {
    final Box<String>? box = _box;
    if (box == null) throw StateError('La cola offline no está inicializada');
    await box.put(operacion.id, jsonEncode(operacion.toJson()));
    debugPrint('🕓 [ColaOffline] Encolada ${operacion.tipo} (${operacion.clave}). Total: $total');
    notifyListeners();
  }

  Future<void> eliminar(String id) async {
    await _box?.delete(id);
    notifyListeners();
  }

  Future<void> registrarIntento(OperacionPendiente operacion, String error) async {
    await _box?.put(operacion.id, jsonEncode(operacion.conIntento(error).toJson()));
  }
}
