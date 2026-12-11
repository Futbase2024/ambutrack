import 'package:equatable/equatable.dart';

import 'pedido_reposicion_entity.dart';

/// Botella de gas medicinal de un vehículo (una unidad de una línea de dotación) con su última lectura
class BotellaOxigenoEntity extends Equatable {
  const BotellaOxigenoEntity({
    required this.stockVehiculoId,
    required this.productoId,
    required this.productoNombre,
    required this.posicion,
    this.nivelPct,
    this.registradoAt,
    this.registradoPorNombre,
    this.vehiculoId,
    this.matricula,
    this.numeroInterno,
    this.umbralBajoPct = umbralBajo,
    this.umbralMedioPct = umbralMedio,
  });

  /// Umbral bajo por defecto (%), si la empresa no ha configurado otro
  static const int umbralBajo = 25;

  /// Umbral de aviso (ámbar) por defecto (%)
  static const int umbralMedio = 50;

  /// Nivel (%) igual o inferior al que se pide reposición automáticamente (parámetro de la empresa)
  final int umbralBajoPct;

  /// Nivel (%) hasta el que se avisa en ámbar (parámetro de la empresa)
  final int umbralMedioPct;

  final String stockVehiculoId;
  final String productoId;
  final String productoNombre;

  /// Número de botella dentro de la línea (1..n)
  final int posicion;

  /// Último nivel registrado (0-100); null si nunca se ha registrado
  final int? nivelPct;
  final DateTime? registradoAt;

  /// Nombre en MAYÚSCULAS de quien registró la última lectura
  final String? registradoPorNombre;

  /// Vehículo de la botella (solo en el estado de toda la flota)
  final String? vehiculoId;
  final String? matricula;
  final String? numeroInterno;

  /// Clave única de la botella (línea + posición)
  String get clave => '$stockVehiculoId#$posicion';

  bool get sinLectura => nivelPct == null;

  bool get bajo => (nivelPct ?? 100) <= umbralBajoPct;

  /// Con lectura y por debajo del umbral de aviso, sin llegar a bajo
  bool get medio {
    final int? n = nivelPct;
    return n != null && n > umbralBajoPct && n <= umbralMedioPct;
  }

  @override
  List<Object?> get props => <Object?>[
    stockVehiculoId,
    posicion,
    nivelPct,
    registradoAt,
    vehiculoId,
    umbralBajoPct,
    umbralMedioPct,
  ];
}

/// Nivel leído de una botella para enviar
class LecturaOxigeno extends Equatable {
  const LecturaOxigeno({required this.stockVehiculoId, required this.posicion, required this.nivelPct});

  final String stockVehiculoId;
  final int posicion;
  final int nivelPct;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'stock_vehiculo_id': stockVehiculoId,
    'posicion': posicion,
    'nivel_pct': nivelPct,
  };

  @override
  List<Object?> get props => <Object?>[stockVehiculoId, posicion, nivelPct];
}

/// Resultado de registrar lecturas: cuántas se guardaron y qué solicitudes se crearon u omitieron
class ResultadoLecturasOxigeno extends Equatable {
  const ResultadoLecturasOxigeno({
    required this.lecturas,
    required this.umbral,
    this.creadas = const <LineaResultadoReposicion>[],
    this.omitidas = const <LineaResultadoReposicion>[],
  });

  final int lecturas;
  final int umbral;
  final List<LineaResultadoReposicion> creadas;
  final List<LineaResultadoReposicion> omitidas;

  @override
  List<Object?> get props => <Object?>[lecturas, umbral, creadas, omitidas];
}
