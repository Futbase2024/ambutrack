import '../../incidencias_vehiculo/entities/incidencia_vehiculo_entity.dart';
import '../entities/cambio_estado_incidencia_entity.dart';
import '../entities/cita_mantenimiento_entity.dart';
import '../entities/movimiento_almacen_entity.dart';

String? _textoONulo(Object? v) {
  final String? s = v?.toString();
  return (s == null || s.trim().isEmpty) ? null : s;
}

DateTime? _fecha(Object? v) => DateTime.tryParse(v?.toString() ?? '')?.toLocal();

/// Modelo de una fila de `fn_jm_agenda`
class CitaMantenimientoSupabaseModel {
  const CitaMantenimientoSupabaseModel(this.json);

  factory CitaMantenimientoSupabaseModel.fromJson(Map<String, dynamic> json) => CitaMantenimientoSupabaseModel(json);

  final Map<String, dynamic> json;

  CitaMantenimientoEntity toEntity() {
    return CitaMantenimientoEntity(
      id: json['id']?.toString() ?? '',
      origen: json['origen']?.toString() ?? 'mantenimiento',
      tipo: TipoCitaMantenimiento.desde(json['tipo']?.toString()),
      estado: json['estado']?.toString() ?? '',
      vehiculoId: json['vehiculo_id']?.toString() ?? '',
      matricula: (json['matricula']?.toString() ?? '').toUpperCase(),
      numeroInterno: _textoONulo(json['numero_interno']),
      // `fecha` es un DATE: se interpreta como día local, sin conversión de zona
      fecha: DateTime.tryParse(json['fecha']?.toString() ?? '') ?? DateTime.now(),
      inicio: _fecha(json['inicio']),
      fin: _fecha(json['fin']),
      lugar: _textoONulo(json['lugar']),
      descripcion: _textoONulo(json['descripcion']),
      avisoTraficoAt: _fecha(json['aviso_trafico_at']),
    );
  }
}

/// Modelo de una fila de `fn_jm_historial_incidencia`
class CambioEstadoIncidenciaSupabaseModel {
  const CambioEstadoIncidenciaSupabaseModel(this.json);

  factory CambioEstadoIncidenciaSupabaseModel.fromJson(Map<String, dynamic> json) =>
      CambioEstadoIncidenciaSupabaseModel(json);

  final Map<String, dynamic> json;

  CambioEstadoIncidenciaEntity toEntity() {
    return CambioEstadoIncidenciaEntity(
      estado: EstadoIncidenciaExtension.fromJson(json['estado']?.toString() ?? 'reportada'),
      fecha: _fecha(json['fecha']) ?? DateTime.now(),
      usuarioNombre: _textoONulo(json['usuario_nombre']),
    );
  }
}

/// Modelo de una fila de `movimientos_stock` con producto y vehículo embebidos
class MovimientoAlmacenSupabaseModel {
  const MovimientoAlmacenSupabaseModel(this.json);

  factory MovimientoAlmacenSupabaseModel.fromJson(Map<String, dynamic> json) => MovimientoAlmacenSupabaseModel(json);

  final Map<String, dynamic> json;

  /// Columnas a pedir (embebidos con FK explícita: la tabla tiene dos FK a `tvehiculos`)
  static const String select =
      'id, tipo, cantidad, lote, motivo, created_at, id_almacen_origen, id_almacen_destino, '
      'productos(nombre), vehiculo:tvehiculos!movimientos_stock_vehiculo_id_fkey(matricula, numero_interno, alias)';

  MovimientoAlmacenEntity toEntity() {
    final Object? producto = json['productos'];
    final Object? vehiculo = json['vehiculo'];
    final Map<String, dynamic> v = vehiculo is Map<String, dynamic> ? vehiculo : const <String, dynamic>{};
    final Object? cantidad = json['cantidad'];
    return MovimientoAlmacenEntity(
      id: json['id']?.toString() ?? '',
      tipo: json['tipo']?.toString() ?? '',
      productoNombre: ((producto is Map<String, dynamic> ? producto['nombre'] : null)?.toString() ?? 'Producto')
          .toUpperCase(),
      cantidad: cantidad is num ? cantidad.toInt() : int.tryParse(cantidad?.toString() ?? '') ?? 0,
      saleDelAlmacen: json['id_almacen_origen'] != null,
      fecha: _fecha(json['created_at']) ?? DateTime.now(),
      lote: _textoONulo(json['lote']),
      vehiculoMatricula: _textoONulo(v['matricula'])?.toUpperCase(),
      vehiculoIndicativo: _textoONulo(v['alias']) ?? _textoONulo(v['numero_interno']),
      motivo: _textoONulo(json['motivo']),
    );
  }
}
