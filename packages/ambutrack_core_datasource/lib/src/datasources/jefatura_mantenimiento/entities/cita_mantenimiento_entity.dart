import 'package:equatable/equatable.dart';

/// Tipo de cita que programa el jefe de mantenimiento
enum TipoCitaMantenimiento {
  revision('revision', 'Revisión'),
  reparacion('reparacion', 'Reparación'),
  itv('itv', 'ITV');

  const TipoCitaMantenimiento(this.valor, this.nombre);

  /// Valor que esperan las RPC `fn_jm_*`
  final String valor;

  /// Texto para mostrar
  final String nombre;

  static TipoCitaMantenimiento desde(String? valor) => TipoCitaMantenimiento.values.firstWhere(
    (TipoCitaMantenimiento t) => t.valor == valor,
    orElse: () => TipoCitaMantenimiento.revision,
  );
}

/// Cita de la agenda de mantenimiento (mantenimiento programado o ITV pendiente)
class CitaMantenimientoEntity extends Equatable {
  const CitaMantenimientoEntity({
    required this.id,
    required this.origen,
    required this.tipo,
    required this.estado,
    required this.vehiculoId,
    required this.matricula,
    required this.fecha,
    this.numeroInterno,
    this.inicio,
    this.fin,
    this.lugar,
    this.descripcion,
    this.avisoTraficoAt,
  });

  final String id;

  /// 'mantenimiento' o 'itv' (tabla de origen)
  final String origen;
  final TipoCitaMantenimiento tipo;
  final String estado;
  final String vehiculoId;
  final String matricula;
  final String? numeroInterno;

  /// Día de la cita
  final DateTime fecha;

  /// Franja en la que el vehículo no estará disponible
  final DateTime? inicio;
  final DateTime? fin;
  final String? lugar;
  final String? descripcion;

  /// Momento en que se avisó al jefe de tráfico (null si no se avisó)
  final DateTime? avisoTraficoAt;

  bool get traficoAvisado => avisoTraficoAt != null;

  @override
  List<Object?> get props => <Object?>[id, origen, estado, fecha, inicio, fin, avisoTraficoAt];
}
