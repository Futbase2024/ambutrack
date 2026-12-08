import 'dart:convert';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../notificaciones/services/notificacion_canales.dart';
import '../domain/repositories/turno_actual_repository.dart';
import '../domain/services/calculador_avisos_jornada.dart';

/// Avisos locales de fin y exceso de jornada
///
/// Se programan en el sistema al iniciar turno (funcionan con la app cerrada
/// y sin cobertura) y se cancelan al finalizar la jornada o cerrar sesión.
/// La red de seguridad en servidor (`fn_vigilar_jornadas_excedidas`) avisa a
/// coordinación si la jornada sigue abierta pasado el umbral.
class AvisosJornadaService {
  AvisosJornadaService(this._repository) : _plugin = FlutterLocalNotificationsPlugin();

  final TurnoActualRepository _repository;
  final FlutterLocalNotificationsPlugin _plugin;

  /// `id` del payload: al tocar el aviso se abre Registro horario
  static const String payloadId = 'aviso_jornada_local';

  /// Rango de IDs reservado para estos avisos
  static const int _idBase = 471000;

  bool _tzListo = false;

  /// Programa los avisos para [finPrevisto] (sustituye a los anteriores)
  Future<void> programar(DateTime finPrevisto, {ConfigJornadaEntity? config}) async {
    try {
      final ConfigJornadaEntity cfg = config ?? await _config();
      await cancelar();
      _iniciarZonas();
      final List<AvisoJornada> avisos =
          CalculadorAvisosJornada.calcular(finPrevisto: finPrevisto, config: cfg, ahora: DateTime.now());
      for (final AvisoJornada aviso in avisos) {
        await _plugin.zonedSchedule(
          _idBase + aviso.indice,
          aviso.titulo,
          aviso.mensaje,
          tz.TZDateTime.from(aviso.cuando, tz.UTC),
          _detalles(aviso.mensaje),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          payload: jsonEncode(<String, String>{'id': payloadId, 'tipo': NotificacionTipo.alerta.value}),
        );
      }
      debugPrint('⏰ [AvisosJornada] ${avisos.length} avisos programados (salida ${finPrevisto.toLocal()})');
    } catch (e) {
      // Los avisos son una ayuda: nunca deben romper el fichaje
      debugPrint('⚠️ [AvisosJornada] No se pudieron programar los avisos: $e');
    }
  }

  /// Cancela todos los avisos de jornada pendientes
  Future<void> cancelar() async {
    try {
      for (int i = 0; i < CalculadorAvisosJornada.maxAvisosTotales; i++) {
        await _plugin.cancel(_idBase + i);
      }
    } catch (e) {
      debugPrint('⚠️ [AvisosJornada] No se pudieron cancelar los avisos: $e');
    }
  }

  /// Reprograma según el turno abierto en BD (al abrir la app o entrar en sesión).
  ///
  /// Cubre reinstalaciones, cambios de móvil o avisos borrados por el sistema.
  Future<void> sincronizar(String idPersonal) async {
    try {
      final InicioTurnoEntity? abierto = await _repository.obtenerInicioAbierto(idPersonal);
      final DateTime? fin = abierto?.finPrevisto;
      if (fin == null) {
        await cancelar();
        return;
      }
      await programar(fin);
    } catch (e) {
      debugPrint('⚠️ [AvisosJornada] No se pudo sincronizar: $e');
    }
  }

  Future<ConfigJornadaEntity> _config() async {
    try {
      return await _repository.obtenerConfigJornada();
    } catch (e) {
      debugPrint('⚠️ [AvisosJornada] Configuración por defecto: $e');
      return const ConfigJornadaEntity();
    }
  }

  void _iniciarZonas() {
    if (!_tzListo) {
      tz_data.initializeTimeZones();
      _tzListo = true;
    }
  }

  NotificationDetails _detalles(String mensaje) {
    final AndroidNotificationChannel canal = NotificacionCanales.canal(NotificacionCanales.jornada);
    return NotificationDetails(
      android: AndroidNotificationDetails(
        canal.id,
        canal.name,
        channelDescription: canal.description,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        styleInformation: BigTextStyleInformation(mensaje),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        presentBadge: false,
        interruptionLevel: InterruptionLevel.active,
      ),
    );
  }
}
