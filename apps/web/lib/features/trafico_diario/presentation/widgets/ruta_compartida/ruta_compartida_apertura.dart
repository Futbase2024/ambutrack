import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/resolutor_puntos_ruta.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_dialog.dart';
import 'package:flutter/material.dart';

/// Abre la ruta compartida de un conductor desde su jornada
class RutaCompartidaApertura {
  const RutaCompartidaApertura._();

  static const Duration _gpsVigente = Duration(hours: 3);

  static Future<void> abrir(
    BuildContext context, {
    required RecursoTurno recurso,
    required List<TrasladoEntity> traslados,
    required DateTime dia,
    required UbicacionVehiculoEntity? ultimaUbicacion,
    required String Function(TrasladoEntity t) nombre,
    required LugarTexto lugar,
  }) {
    final CalculoRutaCompartida calculo = CalculoRutaCompartida(resolutor: ResolutorPuntosRuta(lugar: lugar));
    // Una posición de hace horas (vehículo apagado, ayer…) no sirve como salida
    final UbicacionVehiculoEntity? u = ultimaUbicacion;
    final UbicacionVehiculoEntity? gps =
        u != null && DateTime.now().difference(u.timestamp) < _gpsVigente ? u : null;
    return RutaCompartidaDialog.show(
      context,
      RutaCompartidaDialog(
        conductor: recurso.nombreConductor,
        calcular: () => calculo.calcular(
          traslados: traslados,
          nombre: nombre,
          dia: dia,
          capacidad: CapacidadVehiculo.desde(camillas: recurso.capacidadCamilla, asientos: recurso.capacidadPasajeros),
          posicion: gps == null ? null : PuntoRuta(latitud: gps.latitud, longitud: gps.longitud, nombre: 'Vehículo'),
        ),
        guardar: (PropuestaRutaCompartida p) => _guardar(p, traslados),
      ),
    );
  }

  /// Ruta hecha a mano desde el mapa con los traslados elegidos por coordinación.
  ///
  /// Si todos son del mismo conductor se usan las plazas de su vehículo; si no,
  /// las plazas por defecto. Sale de la primera recogida (se planifica de antemano).
  static Future<void> abrirSeleccion(
    BuildContext context, {
    required List<TrasladoEntity> traslados,
    required List<RecursoTurno> recursos,
    required DateTime dia,
    required String Function(TrasladoEntity t) nombre,
    required LugarTexto lugar,
  }) {
    final CalculoRutaCompartida calculo = CalculoRutaCompartida(resolutor: ResolutorPuntosRuta(lugar: lugar));
    final Set<String?> conductores = traslados.map((TrasladoEntity t) => t.idConductor).toSet();
    final RecursoTurno? recurso = conductores.length == 1 && conductores.first != null
        ? recursos.where((RecursoTurno r) => r.idConductor == conductores.first).firstOrNull
        : null;
    final int n = traslados.length;
    return RutaCompartidaDialog.show(
      context,
      RutaCompartidaDialog(
        conductor: recurso?.nombreConductor ?? '$n traslado${n == 1 ? '' : 's'} elegido${n == 1 ? '' : 's'}',
        calcular: () => calculo.calcular(
          traslados: traslados,
          nombre: nombre,
          dia: dia,
          capacidad: recurso == null
              ? CapacidadVehiculo.porDefecto
              : CapacidadVehiculo.desde(camillas: recurso.capacidadCamilla, asientos: recurso.capacidadPasajeros),
        ),
        guardar: (PropuestaRutaCompartida p) => _guardar(p, traslados),
      ),
    );
  }

  static Future<void> _guardar(PropuestaRutaCompartida p, List<TrasladoEntity> traslados) {
    final RutasCompartidasDataSource rutas = RutasCompartidasDataSourceFactory.createSupabase();
    return rutas.guardar(
      p.orden,
      // Los que se quedan fuera (sin ubicar o ya en curso) pierden el orden anterior
      quitar: <String>[
        for (final TrasladoEntity t in traslados)
          if (!p.traslados.containsKey(t.id)) t.id,
      ],
    );
  }
}
