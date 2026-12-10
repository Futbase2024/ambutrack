import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

import 'jm_formato.dart';

/// Incidencia con la etiqueta de su vehículo
class JmIncidenciaConVehiculo extends Equatable {
  const JmIncidenciaConVehiculo({required this.incidencia, required this.vehiculo});

  final IncidenciaVehiculoEntity incidencia;

  /// Indicativo/matrícula (o "Vehículo" si no se encuentra)
  final String vehiculo;

  @override
  List<Object?> get props => <Object?>[incidencia, vehiculo];
}

/// Línea de stock de almacén con el nombre del producto
class JmLineaStock extends Equatable {
  const JmLineaStock({required this.stock, required this.producto});

  final StockEntity stock;
  final String producto;

  bool get stockBajo => stock.cantidadMinima > 0 && stock.bajoCantidadMinima;

  /// Días hasta caducar (null si no caduca)
  int? get diasCaducidad {
    final DateTime? f = stock.fechaCaducidad;
    if (f == null) {
      return null;
    }
    final DateTime hoy = DateTime.now();
    return DateTime(f.year, f.month, f.day).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
  }

  /// Requiere atención: stock bajo o caduca en ≤30 días (o caducado)
  bool get requiereAtencion => stockBajo || (diasCaducidad != null && diasCaducidad! <= 30);

  @override
  List<Object?> get props => <Object?>[stock, producto];
}

/// Une líneas de stock con los nombres de producto (en MAYÚSCULAS)
List<JmLineaStock> lineasStock(List<StockEntity> stock, List<ProductoEntity> productos) {
  final Map<String, String> nombres = <String, String>{
    for (final ProductoEntity p in productos) p.id: p.nombre.toUpperCase(),
  };
  return stock
      .where((StockEntity s) => s.activo)
      .map((StockEntity s) => JmLineaStock(stock: s, producto: nombres[s.idProducto] ?? 'PRODUCTO'))
      .toList()
    ..sort((JmLineaStock a, JmLineaStock b) => a.producto.compareTo(b.producto));
}

/// Etiqueta de vehículo por ID
Map<String, String> etiquetasVehiculos(List<VehiculoEntity> vehiculos) => <String, String>{
  for (final VehiculoEntity v in vehiculos) v.id: etiquetaVehiculo(v),
};

/// Datos calculados para la pantalla de Inicio del jefe de mantenimiento
class JmResumenFlota extends Equatable {
  const JmResumenFlota({
    required this.operativos,
    required this.enTaller,
    required this.deBaja,
    required this.incidenciasAbiertas,
    required this.urgentes,
    required this.vencimientos,
    required this.material,
  });

  factory JmResumenFlota.calcular({
    required List<VehiculoEntity> vehiculos,
    required List<IncidenciaVehiculoEntity> incidencias,
    required List<AlertaMantenimientoEntity> alertas,
    required List<JmLineaStock> stock,
  }) {
    int contar(bool Function(VehiculoEntity) f) => vehiculos.where(f).length;
    final Map<String, String> etiquetas = etiquetasVehiculos(vehiculos);
    final List<IncidenciaVehiculoEntity> abiertas = incidencias.where(incidenciaAbierta).toList();
    final List<IncidenciaVehiculoEntity> urgentes =
        abiertas
            .where(
              (IncidenciaVehiculoEntity i) =>
                  i.prioridad == PrioridadIncidencia.alta || i.prioridad == PrioridadIncidencia.critica,
            )
            .toList()
          ..sort((IncidenciaVehiculoEntity a, IncidenciaVehiculoEntity b) => a.fechaReporte.compareTo(b.fechaReporte));
    final List<AlertaMantenimientoEntity> plazos =
        alertas.where((AlertaMantenimientoEntity a) => a.abierta && a.esPlazo && a.dias <= 30).toList()
          ..sort((AlertaMantenimientoEntity a, AlertaMantenimientoEntity b) => a.dias.compareTo(b.dias));
    return JmResumenFlota(
      operativos: contar((VehiculoEntity v) => v.estado == VehiculoEstado.activo),
      enTaller: contar(
        (VehiculoEntity v) => v.estado == VehiculoEstado.reparacion || v.estado == VehiculoEstado.mantenimiento,
      ),
      deBaja: contar((VehiculoEntity v) => v.estado == VehiculoEstado.baja),
      incidenciasAbiertas: abiertas.length,
      urgentes: urgentes
          .take(5)
          .map(
            (IncidenciaVehiculoEntity i) =>
                JmIncidenciaConVehiculo(incidencia: i, vehiculo: etiquetas[i.vehiculoId] ?? 'Vehículo'),
          )
          .toList(),
      vencimientos: plazos.take(6).toList(),
      material: stock.where((JmLineaStock l) => l.requiereAtencion).take(6).toList(),
    );
  }

  final int operativos;
  final int enTaller;
  final int deBaja;
  final int incidenciasAbiertas;
  final List<JmIncidenciaConVehiculo> urgentes;
  final List<AlertaMantenimientoEntity> vencimientos;
  final List<JmLineaStock> material;

  @override
  List<Object?> get props => <Object?>[
    operativos,
    enTaller,
    deBaja,
    incidenciasAbiertas,
    urgentes,
    vencimientos,
    material,
  ];
}
