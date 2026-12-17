import 'package:equatable/equatable.dart';

/// De dónde sale el punto de una dirección
enum FuenteUbicacion {
  /// Buscador de direcciones: puede caer en el centro del pueblo → "sin revisar"
  auto('auto'),

  /// Colocado o confirmado por una persona en el mapa → "revisada"
  manual('manual');

  const FuenteUbicacion(this.valor);

  /// Valor en BD (`*_geo_fuente`)
  final String valor;

  static FuenteUbicacion? desde(String? valor) {
    for (final FuenteUbicacion f in values) {
      if (f.valor == valor) {
        return f;
      }
    }
    return null;
  }
}

/// Punto (coordenadas) del domicilio de un paciente o de un centro hospitalario
class UbicacionDireccionEntity extends Equatable {
  const UbicacionDireccionEntity({
    required this.latitud,
    required this.longitud,
    required this.fuente,
  });

  final double latitud;
  final double longitud;
  final FuenteUbicacion fuente;

  /// Una persona lo ha colocado o confirmado
  bool get revisada => fuente == FuenteUbicacion.manual;

  UbicacionDireccionEntity copyWith({double? latitud, double? longitud, FuenteUbicacion? fuente}) {
    return UbicacionDireccionEntity(
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      fuente: fuente ?? this.fuente,
    );
  }

  @override
  List<Object?> get props => <Object?>[latitud, longitud, fuente];
}
