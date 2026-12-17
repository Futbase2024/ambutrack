import 'package:equatable/equatable.dart';

/// Posición de las dos paradas de un traslado en la ruta compartida del conductor
class OrdenRutaTrasladoEntity extends Equatable {
  const OrdenRutaTrasladoEntity({
    required this.trasladoId,
    required this.ordenRecogida,
    required this.ordenEntrega,
  });

  final String trasladoId;

  /// 1, 2, 3… (posición de la parada "recoger")
  final int ordenRecogida;

  /// Siempre mayor que [ordenRecogida]
  final int ordenEntrega;

  @override
  List<Object?> get props => <Object?>[trasladoId, ordenRecogida, ordenEntrega];
}
