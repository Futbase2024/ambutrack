import 'package:equatable/equatable.dart';

/// Estado genérico de una carga: cargando, datos o error
class JpCargaState<T> extends Equatable {
  const JpCargaState({this.cargando = true, this.datos, this.error});

  final bool cargando;
  final T? datos;
  final String? error;

  JpCargaState<T> conDatos(T datos) => JpCargaState<T>(cargando: false, datos: datos);

  JpCargaState<T> conError(String error) => JpCargaState<T>(cargando: false, datos: datos, error: error);

  JpCargaState<T> recargando() => JpCargaState<T>(datos: datos);

  @override
  List<Object?> get props => <Object?>[cargando, datos, error];
}

/// Mensaje legible de una excepción (quita el prefijo "Exception: ")
String jpMensajeError(Object e) => e.toString().replaceFirst('Exception: ', '');
