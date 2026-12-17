/// Modelos de la ruta compartida: un vehículo que lleva a varios pacientes a la
/// vez (recoge a varios y los va dejando en su destino).
///
/// Convención de índices de la matriz de tiempos:
/// - 0 = salida (última posición del vehículo)
/// - pasajero i: recogida = `1 + 2·i`, destino = `2 + 2·i`
library;

/// Punto geográfico de la ruta
class PuntoRuta {
  const PuntoRuta({required this.latitud, required this.longitud, this.nombre});

  final double latitud;
  final double longitud;
  final String? nombre;
}

/// Paciente (un traslado) que hay que recoger y dejar
class PasajeroRuta {
  const PasajeroRuta({
    required this.id,
    required this.recogida,
    required this.destino,
    this.nombre,
    this.camilla = false,
    this.plazasSentado = 1,
    this.citaSegundos,
    this.recogidaSegundos,
    this.citaDesdeRecogida = false,
  });

  /// Sin cita pero con hora de recogida: cita equivalente = recogida + viaje directo
  PasajeroRuta conCitaDesdeRecogida(double viajeDirectoSegundos) => PasajeroRuta(
    id: id,
    nombre: nombre,
    recogida: recogida,
    destino: destino,
    camilla: camilla,
    plazasSentado: plazasSentado,
    citaSegundos: recogidaSegundos! + viajeDirectoSegundos,
    recogidaSegundos: recogidaSegundos,
    citaDesdeRecogida: true,
  );

  /// Id del traslado
  final String id;
  final String? nombre;
  final PuntoRuta recogida;
  final PuntoRuta destino;

  /// Va en camilla (ocupa una camilla en lugar de un asiento)
  final bool camilla;

  /// Asientos que ocupa (paciente sentado + acompañantes)
  final int plazasSentado;

  /// Hora de la cita en destino, en segundos desde las 00:00 del día (null = sin hora)
  final double? citaSegundos;

  /// Hora de recogida programada, en segundos desde las 00:00 (se usa si no hay cita)
  final double? recogidaSegundos;

  /// true = [citaSegundos] se ha calculado desde la hora de recogida
  final bool citaDesdeRecogida;

  int get asientos => camilla ? plazasSentado - 1 : plazasSentado;

  int get camillas => camilla ? 1 : 0;
}

/// Plazas del vehículo
class CapacidadVehiculo {
  const CapacidadVehiculo({required this.camillas, required this.asientos});

  /// Desde `tvehiculos.capacidad_camilla` / `capacidad_pasajeros`
  factory CapacidadVehiculo.desde({int? camillas, int? asientos}) => CapacidadVehiculo(
    camillas: camillas ?? porDefecto.camillas,
    asientos: asientos ?? porDefecto.asientos,
  );

  /// Sin datos del vehículo: 1 camilla + 2 asientos (conservador)
  static const CapacidadVehiculo porDefecto = CapacidadVehiculo(camillas: 1, asientos: 2);

  final int camillas;
  final int asientos;
}

/// Parada de la ruta propuesta
class ParadaRuta {
  const ParadaRuta({
    required this.pasajero,
    required this.esRecogida,
    required this.llegadaSegundos,
    required this.aBordo,
    this.esperaSegundos = 0,
  });

  final PasajeroRuta pasajero;
  final bool esRecogida;

  /// Segundos desde la salida hasta atender esta parada (tras la espera)
  final double llegadaSegundos;

  /// Pacientes a bordo al salir de esta parada
  final int aBordo;

  /// Segundos que el vehículo espera antes de esta parada (llegó antes de la hora)
  final double esperaSegundos;

  /// Índice del punto en la matriz de tiempos
  static int indice(int pasajero, {required bool recogida}) => 1 + 2 * pasajero + (recogida ? 0 : 1);

  PuntoRuta get punto => esRecogida ? pasajero.recogida : pasajero.destino;
}

/// Resultado de optimizar la ruta
class RutaCompartida {
  const RutaCompartida({
    required this.paradas,
    required this.segundosTotales,
    required this.segundosPorSeparado,
    required this.optima,
    this.avisos = const <String>[],
    this.salidaSegundos,
  });

  final List<ParadaRuta> paradas;

  /// Hora de salida en segundos desde las 00:00 (null = ningún paciente tiene hora)
  final double? salidaSegundos;

  /// Desde la salida hasta dejar al último paciente (conducción + paradas)
  final double segundosTotales;

  /// Lo que costaría hacer los traslados uno detrás de otro, en el orden recibido
  final double segundosPorSeparado;

  /// true = búsqueda exhaustiva (orden óptimo); false = aproximación
  final bool optima;

  final List<String> avisos;

  double get segundosAhorrados => (segundosPorSeparado - segundosTotales).clamp(0, double.infinity);

  int get minutosTotales => (segundosTotales / 60).round();

  int get minutosAhorrados => (segundosAhorrados / 60).round();
}

/// Tiempos de conducción en segundos entre todos los puntos (ver índices arriba)
class MatrizTiempos {
  const MatrizTiempos(this.segundos);

  final List<List<double>> segundos;

  double entre(int desde, int hasta) => segundos[desde][hasta];

  int get tamano => segundos.length;
}

/// Origen de la matriz de tiempos (OSRM, Mapbox, Google…)
abstract class ProveedorMatrizTiempos {
  /// [puntos] en el orden de índices de la matriz
  Future<MatrizTiempos> matriz(List<PuntoRuta> puntos);
}
