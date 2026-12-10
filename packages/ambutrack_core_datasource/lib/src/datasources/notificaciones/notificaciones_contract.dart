import 'dart:async';
import 'entities/notificacion_entity.dart';

/// Contrato para el datasource de notificaciones
abstract class NotificacionesDataSource {
  /// Obtiene todas las notificaciones de un usuario
  Future<List<NotificacionEntity>> getByUsuario(String usuarioId);

  /// Obtiene notificaciones no leídas de un usuario
  Future<List<NotificacionEntity>> getNoLeidas(String usuarioId);

  /// Obtiene el conteo de notificaciones no leídas
  Future<int> getConteoNoLeidas(String usuarioId);

  /// Marca una notificación como leída
  Future<void> marcarComoLeida(String id);

  /// Marca todas las notificaciones de un usuario como leídas
  Future<void> marcarTodasComoLeidas(String usuarioId);

  /// Crea una nueva notificación
  Future<NotificacionEntity> create(NotificacionEntity notificacion);

  /// Elimina una notificación
  Future<void> delete(String id);

  /// Elimina todas las notificaciones de un usuario
  Future<void> deleteAll(String usuarioId);

  /// Elimina múltiples notificaciones por sus IDs
  Future<void> deleteMultiple(List<String> ids);

  /// Stream de notificaciones en tiempo real para un usuario
  Stream<List<NotificacionEntity>> watchNotificaciones(String usuarioId);

  /// Stream del conteo de notificaciones no leídas
  Stream<int> watchConteoNoLeidas(String usuarioId);

  /// Notifica a los jefes de personal sobre una solicitud
  Future<void> notificarJefesPersonal({
    required String tipo,
    required String titulo,
    required String mensaje,
    String? entidadTipo,
    String? entidadId,
    Map<String, dynamic> metadata,
  });

  /// Notifica a los gestores de flota sobre incidencias de vehículos
  ///
  /// Roles notificados: admin, jefe_mantenimiento (las reposiciones van a admin y responsable_farmacia)
  /// [excluirUsuarioId] - ID del usuario a excluir de las notificaciones
  Future<void> notificarGestoresFlota({
    required String tipo,
    required String titulo,
    required String mensaje,
    String? entidadTipo,
    String? entidadId,
    Map<String, dynamic> metadata,
    String? excluirUsuarioId,
  });
}
