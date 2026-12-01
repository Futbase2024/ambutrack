import 'package:equatable/equatable.dart';

/// Preferencias de una rejilla (pantalla) para el usuario autenticado.
///
/// [config] es un JSON libre que interpreta la rejilla: orden, anchos,
/// columnas ocultas y fijadas, densidad y vistas guardadas.
class PreferenciaRejillaEntity extends Equatable {
  const PreferenciaRejillaEntity({required this.gridKey, required this.config, this.updatedAt});

  /// Identificador de la rejilla (una por pantalla)
  final String gridKey;

  final Map<String, dynamic> config;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => <Object?>[gridKey, config, updatedAt];
}
