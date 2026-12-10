import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';

/// Información sobre el estado de la conexión de red
///
/// Proporciona métodos para verificar si el dispositivo tiene conexión a
/// internet.
abstract class NetworkInfo {
  /// Verifica si hay conexión a internet
  Future<bool> get isConnected;
}

/// Implementación de NetworkInfo
///
/// En web NO se usa [InternetConnectionChecker]: al instanciarse lanza fetch a
/// dominios externos (fakestoreapi, etc.) que fallan por CORS y ensucian la
/// consola. El navegador ya gestiona la red y cualquier fallo real aparece en
/// las llamadas a Supabase. Fuera de web el checker se crea solo bajo demanda.
@LazySingleton(as: NetworkInfo)
class NetworkInfoImpl implements NetworkInfo {
  NetworkInfoImpl();

  @override
  Future<bool> get isConnected async => kIsWeb || await InternetConnectionChecker.instance.hasConnection;
}
