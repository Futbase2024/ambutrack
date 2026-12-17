import 'entities/orden_ruta_traslado_entity.dart';

/// Orden de paradas aceptado por coordinación para un conductor que lleva a
/// varios pacientes a la vez (`traslados.ruta_orden_recogida/entrega`).
abstract class RutasCompartidasDataSource {
  /// Guarda el orden de [paradas] y se lo quita a [quitar], en una sola operación
  Future<void> guardar(List<OrdenRutaTrasladoEntity> paradas, {List<String> quitar = const <String>[]});
}
