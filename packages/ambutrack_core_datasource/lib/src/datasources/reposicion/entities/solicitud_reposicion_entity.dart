import 'package:equatable/equatable.dart';

/// Estado de una solicitud de reposición
enum EstadoSolicitudReposicion {
  pendiente('pendiente', 'Pendiente'),
  preparada('preparada', 'Preparada'),
  servida('servida', 'Servida'),
  rechazada('rechazada', 'Rechazada'),
  anulada('anulada', 'Anulada');

  const EstadoSolicitudReposicion(this.valor, this.nombre);

  final String valor;
  final String nombre;

  static EstadoSolicitudReposicion desde(String? v) => EstadoSolicitudReposicion.values.firstWhere(
    (EstadoSolicitudReposicion e) => e.valor == v,
    orElse: () => EstadoSolicitudReposicion.pendiente,
  );
}

/// Por qué se pide reponer
enum CausaReposicion {
  caducidad('caducidad', 'Caducado'),
  falta('falta', 'Falta material'),
  deterioro('deterioro', 'Deteriorado'),
  oxigenoBajo('oxigeno_bajo', 'Oxígeno bajo'),
  consumo('consumo', 'Consumo en servicio'),
  otro('otro', 'Otro');

  const CausaReposicion(this.valor, this.nombre);

  final String valor;
  final String nombre;

  static CausaReposicion desde(String? v) =>
      CausaReposicion.values.firstWhere((CausaReposicion e) => e.valor == v, orElse: () => CausaReposicion.otro);
}

/// Solicitud de reposición de material de un vehículo (`solicitudes_reposicion`)
class SolicitudReposicionEntity extends Equatable {
  const SolicitudReposicionEntity({
    required this.id,
    required this.vehiculoId,
    required this.productoId,
    required this.cantidad,
    required this.causa,
    required this.estado,
    required this.solicitadoPor,
    required this.createdAt,
    this.matricula,
    this.numeroInterno,
    this.productoNombre,
    this.stockVehiculoId,
    this.loteVehiculoId,
    this.loteVehiculo,
    this.loteFechaCaducidad,
    this.observaciones,
    this.solicitanteNombre,
    this.resueltoPor,
    this.resueltaAt,
    this.motivoRechazo,
    this.pedidoId,
    this.notaResolucion,
    this.prepStockId,
    this.prepCantidad,
    this.prepLote,
    this.preparadaAt,
  });

  final String id;
  final String vehiculoId;
  final String? matricula;
  final String? numeroInterno;
  final String productoId;
  final String? productoNombre;
  final String? stockVehiculoId;

  /// Lote del vehículo que motivó la solicitud (p. ej. el caducado)
  final String? loteVehiculoId;
  final String? loteVehiculo;
  final DateTime? loteFechaCaducidad;
  final int cantidad;
  final CausaReposicion causa;
  final String? observaciones;
  final EstadoSolicitudReposicion estado;
  final String solicitadoPor;

  /// Nombre del solicitante en MAYÚSCULAS (si se pudo leer)
  final String? solicitanteNombre;
  final String? resueltoPor;
  final DateTime? resueltaAt;
  final String? motivoRechazo;

  /// Pedido que agrupa varias solicitudes enviadas juntas
  final String? pedidoId;

  /// Cómo se atendió la solicitud cuando se sirvió sin pasar por el almacén
  final String? notaResolucion;

  /// Lote del almacén reservado al preparar (solo en estado `preparada`)
  final String? prepStockId;

  /// Unidades reservadas al preparar
  final int? prepCantidad;

  /// Lote reservado (texto) para mostrarlo en la tarjeta
  final String? prepLote;
  final DateTime? preparadaAt;
  final DateTime createdAt;

  bool get pendiente => estado == EstadoSolicitudReposicion.pendiente;

  bool get preparada => estado == EstadoSolicitudReposicion.preparada;

  /// Sin resolver todavía (pendiente o preparada)
  bool get abierta => pendiente || preparada;

  SolicitudReposicionEntity conSolicitante(String? nombre) => SolicitudReposicionEntity(
    id: id,
    vehiculoId: vehiculoId,
    matricula: matricula,
    numeroInterno: numeroInterno,
    productoId: productoId,
    productoNombre: productoNombre,
    stockVehiculoId: stockVehiculoId,
    loteVehiculoId: loteVehiculoId,
    loteVehiculo: loteVehiculo,
    loteFechaCaducidad: loteFechaCaducidad,
    cantidad: cantidad,
    causa: causa,
    observaciones: observaciones,
    estado: estado,
    solicitadoPor: solicitadoPor,
    solicitanteNombre: nombre,
    resueltoPor: resueltoPor,
    resueltaAt: resueltaAt,
    motivoRechazo: motivoRechazo,
    pedidoId: pedidoId,
    notaResolucion: notaResolucion,
    prepStockId: prepStockId,
    prepCantidad: prepCantidad,
    prepLote: prepLote,
    preparadaAt: preparadaAt,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => <Object?>[id, estado, cantidad, resueltaAt, solicitanteNombre];
}
