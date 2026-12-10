import 'dart:async';
import 'dart:io';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart' show ReposicionException;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Traduce excepciones técnicas a mensajes comprensibles para el usuario
///
/// Nunca se debe mostrar `e.toString()` en pantalla: usar [ErrorMapper.mensaje].
class ErrorMapper {
  const ErrorMapper._();

  static const String _sinConexion = 'No hay conexión a internet. Comprueba la cobertura e inténtalo de nuevo.';
  static const String _sesionCaducada = 'Tu sesión ha caducado. Vuelve a iniciar sesión.';
  static const String _sinPermiso = 'No tienes permiso para realizar esta acción.';
  static const String _noEncontrado = 'El registro ya no existe o ha sido modificado desde otro dispositivo.';
  static const String _duplicado = 'Ya existe un registro con esos datos.';
  static const String _generico = 'Ha ocurrido un error inesperado. Inténtalo de nuevo.';

  /// Fragmentos de texto que identifican errores de red en las librerías HTTP
  static const List<String> _pistasRed = <String>[
    'SocketException',
    'ClientException',
    'Failed host lookup',
    'Connection refused',
    'Connection reset',
    'Connection closed',
    'Network is unreachable',
    'HandshakeException',
    'TimeoutException',
  ];

  /// Indica si el error se debe a falta de conectividad (reintentable)
  static bool esErrorDeRed(Object error) {
    if (error is SocketException || error is TimeoutException || error is HandshakeException) {
      return true;
    }
    if (error is AuthRetryableFetchException) return true;
    final String texto = error.toString();
    return _pistasRed.any(texto.contains);
  }

  /// Indica que el registro no existe (borrado o no visible por RLS)
  static bool esNoEncontrado(Object error) => error is PostgrestException && error.code == 'PGRST116';

  /// Mensaje claro para el usuario. [accion] da contexto ("cambiar el estado").
  static String mensaje(Object error, {String? accion}) {
    final String base = _mensajeBase(error);
    if (accion == null || base == _sinConexion || base == _sesionCaducada) return base;
    return 'No se pudo $accion. $base';
  }

  static String _mensajeBase(Object error) {
    if (esErrorDeRed(error)) return _sinConexion;
    if (error is AuthException) return _sesionCaducada;
    // Reglas de negocio de reposición (FEFO, lote caducado, solicitud duplicada): el mensaje ya es para el usuario
    if (error is ReposicionException) return error.mensaje;
    if (error is PostgrestException) return _mensajePostgrest(error);
    return _generico;
  }

  static String _mensajePostgrest(PostgrestException error) {
    switch (error.code) {
      case '42501':
        return _sinPermiso;
      case 'PGRST116':
        return _noEncontrado;
      case '23505':
        return _duplicado;
      case 'PGRST301':
      case '401':
        return _sesionCaducada;
      default:
        return _generico;
    }
  }
}
