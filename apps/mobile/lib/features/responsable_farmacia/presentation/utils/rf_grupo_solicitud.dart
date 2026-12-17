import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/widgets/badges/app_badge_estado.dart';
import 'rf_formato.dart';

/// Disponibilidad en el almacén de lo que pide un grupo
enum RfDisponibilidad { ok, bajo, sinStock }

/// Badge de disponibilidad: OK · Stock bajo · Sin stock
AppBadgeEstilo rfEstiloDisponibilidad(RfDisponibilidad d) => switch (d) {
  RfDisponibilidad.ok => AppBadgeEstilo.ok('OK'),
  RfDisponibilidad.bajo => AppBadgeEstilo.aviso('Stock bajo'),
  RfDisponibilidad.sinStock => AppBadgeEstilo.error('Sin stock'),
};

/// Solicitudes que se atienden juntas: un mismo pedido, o el mismo vehículo, técnico, estado y día
class RfGrupoSolicitud extends Equatable {
  const RfGrupoSolicitud(this.lineas);

  /// Nunca vacía
  final List<SolicitudReposicionEntity> lineas;

  SolicitudReposicionEntity get primera => lineas.first;

  String get vehiculo => rfEtiquetaVehiculo(indicativo: primera.numeroInterno, matricula: primera.matricula);

  String get solicitante => (primera.solicitanteNombre ?? 'TÉCNICO').toUpperCase();

  /// Momento de la solicitud más antigua del grupo
  DateTime get creada =>
      lineas.map((SolicitudReposicionEntity s) => s.createdAt).reduce((DateTime a, DateTime b) {
        return a.isBefore(b) ? a : b;
      });

  /// Último momento de resolución (entregadas)
  DateTime? get resuelta {
    final List<DateTime> r = lineas.map((SolicitudReposicionEntity s) => s.resueltaAt).whereType<DateTime>().toList();
    return r.isEmpty ? null : r.reduce((DateTime a, DateTime b) => a.isAfter(b) ? a : b);
  }

  /// Observaciones del técnico (la primera que haya)
  String? get observaciones =>
      lineas.map((SolicitudReposicionEntity s) => s.observaciones).whereType<String>().firstOrNull;

  /// "6 uds Suero 500 ml · 2 uds Adrenalina"
  String get resumen => lineas.map(_textoLinea).join(' · ');

  static String _textoLinea(SolicitudReposicionEntity s) {
    final bool reservada = s.preparada || s.estado == EstadoSolicitudReposicion.servida;
    final int uds = reservada ? (s.prepCantidad ?? s.cantidad) : s.cantidad;
    final String lote = s.prepLote == null ? '' : ' (Lote ${s.prepLote})';
    return '${rfUds(uds)} ${s.productoNombre ?? 'material'}$lote';
  }

  /// Agrupa conservando el orden de aparición de la lista original
  static List<RfGrupoSolicitud> agrupar(List<SolicitudReposicionEntity> lista) {
    final Map<String, List<SolicitudReposicionEntity>> grupos = <String, List<SolicitudReposicionEntity>>{};
    for (final SolicitudReposicionEntity s in lista) {
      final DateTime d = s.createdAt.toLocal();
      final String clave = s.pedidoId ??
          '${s.vehiculoId}|${s.solicitadoPor}|${s.estado.valor}|${d.year}-${d.month}-${d.day}';
      grupos.putIfAbsent(clave, () => <SolicitudReposicionEntity>[]).add(s);
    }
    return grupos.values.map(RfGrupoSolicitud.new).toList();
  }

  @override
  List<Object?> get props => <Object?>[lineas];
}

/// Lo que se va a preparar de una solicitud: lote del almacén, unidades y motivos
class RfPreparacionLinea extends Equatable {
  const RfPreparacionLinea({
    required this.solicitud,
    required this.lote,
    required this.cantidad,
    this.motivoNoFefo,
    this.retirarCaducado = true,
  });

  final SolicitudReposicionEntity solicitud;
  final LoteAlmacenEntity lote;
  final int cantidad;
  final String? motivoNoFefo;
  final bool retirarCaducado;

  @override
  List<Object?> get props => <Object?>[solicitud.id, lote.stockId, cantidad, motivoNoFefo, retirarCaducado];
}
