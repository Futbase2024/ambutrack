import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/services/cola_offline_service.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/traslados_repository.dart';

/// Lógica offline de los cambios de estado de traslados
///
/// Encola el cambio con su hora real cuando no hay red y lo reenvía en orden
/// (FIFO) cuando vuelve la conexión.
class CambiosEstadoOffline {
  CambiosEstadoOffline({
    required TrasladoDataSource dataSource,
    required ColaOfflineService cola,
    Duration esperaReintento = const Duration(seconds: 1),
  })  : _dataSource = dataSource,
        _cola = cola,
        _esperaReintento = esperaReintento;

  static const String tipo = 'cambio_estado_traslado';

  /// Intentos con error NO de red antes de descartar la operación
  static const int maxIntentos = 3;

  final TrasladoDataSource _dataSource;
  final ColaOfflineService _cola;

  /// Pausa antes del reintento inmediato tras un error de red
  final Duration _esperaReintento;
  bool _sincronizando = false;

  int get pendientes => _cola.pendientesDeTipo(tipo).length;

  Future<CambioEstadoResultado> cambiarEstado({
    required TrasladoEntity traslado,
    required EstadoTraslado nuevoEstado,
    required String idUsuario,
    UbicacionEntity? ubicacion,
    String? observaciones,
  }) async {
    final DateTime fechaCambio = DateTime.now();

    // Si ya hay cambios en cola para este traslado, se encola para no desordenar
    if (!_cola.tienePendientesPara(tipo, traslado.id)) {
      Future<TrasladoEntity> enviar() => _dataSource.cambiarEstado(
            idTraslado: traslado.id,
            nuevoEstado: nuevoEstado,
            idUsuario: idUsuario,
            ubicacion: ubicacion,
            observaciones: observaciones,
            fechaCambio: fechaCambio,
          );
      // 2 intentos: un fallo de red puntual (p. ej. conexión reutilizada que
      // Android ya cerró) se resuelve al reintentar con conexión nueva. Es
      // idempotente: se reenvía el mismo estado con la misma hora real.
      for (int intento = 1; intento <= 2; intento++) {
        try {
          final TrasladoEntity remoto = await enviar();
          return CambioEstadoResultado(traslado: remoto, pendienteSincronizar: false);
        } catch (e) {
          if (!ErrorMapper.esErrorDeRed(e)) rethrow;
          debugPrint('📴 [CambiosEstadoOffline] Error de red (intento $intento/2): $e');
          if (intento == 1) await Future<void>.delayed(_esperaReintento);
        }
      }
      debugPrint('📴 [CambiosEstadoOffline] Sin red, se guarda en el dispositivo');
    }

    await _cola.encolar(OperacionPendiente(
      id: const Uuid().v4(),
      tipo: tipo,
      clave: traslado.id,
      creadaEn: fechaCambio,
      payload: <String, dynamic>{
        'id_traslado': traslado.id,
        'estado': nuevoEstado.value,
        'id_usuario': idUsuario,
        'fecha_cambio': fechaCambio.toIso8601String(),
        if (ubicacion != null) 'ubicacion': ubicacion.toJson(),
        if (observaciones != null) 'observaciones': observaciones,
      },
    ));

    return CambioEstadoResultado(
      traslado: aplicarEnLocal(traslado, nuevoEstado, fechaCambio),
      pendienteSincronizar: true,
    );
  }

  /// Envía la cola en orden. Se detiene en el primer error de red.
  Future<int> sincronizar() async {
    if (_sincronizando) return 0;
    _sincronizando = true;
    int enviados = 0;
    try {
      for (final OperacionPendiente op in _cola.pendientesDeTipo(tipo)) {
        final bool continuar = await _enviar(op);
        if (!continuar) break;
        enviados++;
      }
    } finally {
      _sincronizando = false;
    }
    if (enviados > 0) debugPrint('✅ [CambiosEstadoOffline] $enviados cambios sincronizados');
    return enviados;
  }

  /// Devuelve `false` si hay que detener la sincronización (sin red)
  Future<bool> _enviar(OperacionPendiente op) async {
    final Map<String, dynamic> p = op.payload;
    final EstadoTraslado? estado = EstadoTraslado.fromValue(p['estado'] as String?);
    if (estado == null) {
      await _cola.eliminar(op.id);
      return true;
    }
    try {
      await _dataSource.cambiarEstado(
        idTraslado: p['id_traslado'] as String,
        nuevoEstado: estado,
        idUsuario: p['id_usuario'] as String,
        ubicacion: p['ubicacion'] == null
            ? null
            : UbicacionEntity.fromJson(Map<String, dynamic>.from(p['ubicacion'] as Map)),
        observaciones: p['observaciones'] as String?,
        fechaCambio: DateTime.parse(p['fecha_cambio'] as String),
      );
      await _cola.eliminar(op.id);
      return true;
    } catch (e) {
      if (ErrorMapper.esErrorDeRed(e)) return false;
      if (op.intentos + 1 >= maxIntentos) {
        debugPrint('❌ [CambiosEstadoOffline] Descartado tras $maxIntentos intentos: $e');
        await _cola.eliminar(op.id);
      } else {
        await _cola.registrarIntento(op, e.toString());
      }
      return true;
    }
  }

  /// Aplica el cambio en local (misma lógica de cronas que el datasource)
  @visibleForTesting
  static TrasladoEntity aplicarEnLocal(TrasladoEntity t, EstadoTraslado estado, DateTime fecha) {
    final TrasladoEntity base = t.copyWith(estado: estado.value, updatedAt: fecha);
    switch (estado) {
      case EstadoTraslado.enviado:
        return base.copyWith(fechaEnviado: fecha);
      case EstadoTraslado.recibido:
      case EstadoTraslado.recibidoConductor:
        return base.copyWith(fechaRecibidoConductor: fecha);
      case EstadoTraslado.enOrigen:
        return base.copyWith(fechaEnOrigen: fecha);
      case EstadoTraslado.saliendoOrigen:
        return base.copyWith(fechaSaliendoOrigen: fecha);
      case EstadoTraslado.enTransito:
        return base.copyWith(fechaEnTransito: fecha);
      case EstadoTraslado.enDestino:
        return base.copyWith(fechaEnDestino: fecha);
      case EstadoTraslado.finalizado:
        return base.copyWith(fechaFinalizado: fecha);
      default:
        return base;
    }
  }
}
