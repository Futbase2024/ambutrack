import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/widgets/jefatura/jefatura_formato.dart';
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

/// Datos calculados para la pantalla de Inicio del jefe de mantenimiento
class JmResumenFlota extends Equatable {
  const JmResumenFlota({
    required this.total,
    required this.totalUrgentes,
    required this.totalVencimientos,
    required this.operativos,
    required this.enTaller,
    required this.deBaja,
    required this.incidenciasAbiertas,
    required this.urgentes,
    required this.vencimientos,
  });

  factory JmResumenFlota.calcular({
    required List<VehiculoEntity> vehiculos,
    required List<IncidenciaVehiculoEntity> incidencias,
    required List<AlertaMantenimientoEntity> alertas,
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
      total: vehiculos.length,
      totalUrgentes: urgentes.length,
      totalVencimientos: plazos.length,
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
    );
  }

  /// Vehículos de la flota (todos los estados)
  final int total;

  /// Incidencias urgentes abiertas (sin recortar)
  final int totalUrgentes;

  /// Vencimientos en ≤30 días o vencidos (sin recortar)
  final int totalVencimientos;

  final int operativos;
  final int enTaller;
  final int deBaja;
  final int incidenciasAbiertas;
  final List<JmIncidenciaConVehiculo> urgentes;
  final List<AlertaMantenimientoEntity> vencimientos;

  @override
  List<Object?> get props => <Object?>[
    total,
    totalUrgentes,
    totalVencimientos,
    operativos,
    enTaller,
    deBaja,
    incidenciasAbiertas,
    urgentes,
    vencimientos,
  ];
}
