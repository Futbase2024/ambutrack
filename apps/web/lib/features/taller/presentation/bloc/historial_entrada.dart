import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Tipo de entrada del historial del vehículo
enum HistorialTipo {
  reparacion('Reparación'),
  mantenimiento('Mantenimiento'),
  itv('ITV / revisión');

  const HistorialTipo(this.displayName);

  final String displayName;
}

/// Situación de la entrada: realizada o anulada/cancelada
enum HistorialSituacion { terminada, anulada }

/// Fila del historial unificado (órdenes de reparación, mantenimientos e ITV).
///
/// Modelo de presentación de solo lectura: conserva la entidad de origen para
/// la ficha de detalle.
class HistorialEntrada extends Equatable {
  const HistorialEntrada({
    required this.id,
    required this.tipo,
    required this.situacion,
    required this.estadoTexto,
    required this.concepto,
    required this.fechaEntrada,
    required this.coste,
    this.referencia,
    this.vehiculoId,
    this.vehiculoMatricula,
    this.taller,
    this.fechaSalida,
    this.orden,
    this.mantenimiento,
    this.itv,
  });

  factory HistorialEntrada.deOrden(OrdenReparacionEntity o) => HistorialEntrada(
    id: 'orden_${o.id}',
    tipo: HistorialTipo.reparacion,
    situacion: o.estado == EstadoOrdenReparacion.anulada ? HistorialSituacion.anulada : HistorialSituacion.terminada,
    estadoTexto: o.estado.displayName,
    concepto: o.origen.displayName,
    referencia: o.numeroOrden.isEmpty ? null : o.numeroOrden,
    vehiculoId: o.vehiculoId,
    vehiculoMatricula: o.vehiculoMatricula,
    taller: o.tallerNombre,
    fechaEntrada: o.fechaEntrada,
    fechaSalida: o.fechaFinalizacion ?? o.fechaCierre,
    coste: o.costoTotal,
    orden: o,
  );

  factory HistorialEntrada.deMantenimiento(MantenimientoEntity m, String? matricula) => HistorialEntrada(
    id: 'mant_${m.id}',
    tipo: HistorialTipo.mantenimiento,
    situacion: m.estado == EstadoMantenimiento.cancelado ? HistorialSituacion.anulada : HistorialSituacion.terminada,
    estadoTexto: m.estado.displayName,
    concepto: m.tipoMantenimiento.displayName,
    referencia: (m.numeroOrden ?? '').trim().isEmpty ? null : m.numeroOrden,
    vehiculoId: m.vehiculoId,
    vehiculoMatricula: matricula,
    taller: m.taller,
    fechaEntrada: m.fechaInicio ?? m.fecha,
    fechaSalida: m.fechaFin ?? m.fecha,
    coste: m.costoTotal,
    mantenimiento: m,
  );

  factory HistorialEntrada.deItv(ItvRevisionEntity i, String? matricula) => HistorialEntrada(
    id: 'itv_${i.id}',
    tipo: HistorialTipo.itv,
    situacion: i.estado == EstadoItvRevision.cancelada ? HistorialSituacion.anulada : HistorialSituacion.terminada,
    estadoTexto: i.estado.displayName,
    concepto: '${i.tipo.displayName} · ${i.resultado.displayName}',
    referencia: (i.numeroDocumento ?? '').trim().isEmpty ? null : i.numeroDocumento,
    vehiculoId: i.vehiculoId,
    vehiculoMatricula: matricula,
    taller: i.taller,
    fechaEntrada: i.fecha,
    fechaSalida: i.fecha,
    coste: i.costoTotal,
    itv: i,
  );

  final String id;
  final HistorialTipo tipo;
  final HistorialSituacion situacion;
  final String estadoTexto;

  /// Origen de la orden, tipo de mantenimiento o tipo y resultado de la ITV
  final String concepto;

  /// Nº de orden, nº de orden del mantenimiento o nº de documento de la ITV
  final String? referencia;
  final String? vehiculoId;
  final String? vehiculoMatricula;
  final String? taller;
  final DateTime fechaEntrada;
  final DateTime? fechaSalida;
  final double coste;
  final OrdenReparacionEntity? orden;
  final MantenimientoEntity? mantenimiento;
  final ItvRevisionEntity? itv;

  /// Días entre entrada y salida (null si no hay salida)
  int? get dias {
    final DateTime? salida = fechaSalida;
    if (salida == null) {
      return null;
    }
    final int d = salida.toLocal().difference(fechaEntrada.toLocal()).inDays;
    return d < 0 ? 0 : d;
  }

  @override
  List<Object?> get props => <Object?>[id, tipo, situacion, estadoTexto, concepto, referencia, fechaSalida, coste];
}

/// Construye el historial unificado de un conjunto de datos.
///
/// - Órdenes: solo las terminadas (finalizada, cerrada) o anuladas.
/// - Mantenimientos: completados o cancelados, salvo los que ya tienen una
///   orden de reparación asociada (su coste está en la orden).
/// - ITV: realizadas o canceladas (las pendientes no son historial).
List<HistorialEntrada> construirHistorial({
  required List<OrdenReparacionEntity> ordenes,
  required List<MantenimientoEntity> mantenimientos,
  required List<ItvRevisionEntity> itv,
  required Map<String, String> matriculas,
}) {
  final Set<String> mantenimientosConOrden = <String>{
    for (final OrdenReparacionEntity o in ordenes)
      if (o.mantenimientoId != null) o.mantenimientoId!,
  };
  return <HistorialEntrada>[
    for (final OrdenReparacionEntity o in ordenes)
      if (!o.estado.isActiva) HistorialEntrada.deOrden(o),
    for (final MantenimientoEntity m in mantenimientos)
      if ((m.estado == EstadoMantenimiento.completado || m.estado == EstadoMantenimiento.cancelado) &&
          !mantenimientosConOrden.contains(m.id))
        HistorialEntrada.deMantenimiento(m, matriculas[m.vehiculoId]),
    for (final ItvRevisionEntity i in itv)
      if (i.estado == EstadoItvRevision.realizada || i.estado == EstadoItvRevision.cancelada)
        HistorialEntrada.deItv(i, matriculas[i.vehiculoId]),
  ];
}
