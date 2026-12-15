/// Categorías / funciones que trabajan en vehículo; el resto ocupa un puesto
const List<String> _categoriasConVehiculo = <String>['CONDUCTOR', 'TECNICO', 'TES'];

/// Si [categoria] trabaja en vehículo: conductor, técnico o TES.
/// Sin categoría se asume que sí (no se oculta el vehículo por falta de datos).
bool categoriaLlevaVehiculo(String? categoria) {
  final String c = (categoria ?? '').trim().toUpperCase().replaceAll('É', 'E');
  if (c.isEmpty) {
    return true;
  }
  return _categoriasConVehiculo.any(c.startsWith);
}
