import 'package:json_annotation/json_annotation.dart';

import '../../traslados/entities/ubicacion_entity.dart';
import '../entities/incidencia_traslado_entity.dart';
import '../entities/incidencia_traslado_enums.dart';

part 'incidencia_traslado_supabase_model.g.dart';

/// DTO de la tabla `traslados_incidencias` (con el traslado embebido opcional)
@JsonSerializable(createToJson: false)
class IncidenciaTrasladoSupabaseModel {
  const IncidenciaTrasladoSupabaseModel({
    required this.id,
    required this.trasladoId,
    required this.motivoCodigo,
    required this.mensaje,
    required this.reportadoPor,
    required this.reportadoPorNombre,
    required this.fechaReporte,
    required this.estado,
    this.motivoId,
    this.notaConductor,
    this.ubicacion,
    this.estadoTraslado,
    this.resolucion,
    this.respuestaCoordinacion,
    this.respuestas,
    this.actualizaciones,
    this.trasladosAfectados,
    this.fechaAtendida,
    this.resueltaPorNombre,
    this.fechaResolucion,
    this.traslado,
    this.origen,
    this.estadoPrevio,
  });

  factory IncidenciaTrasladoSupabaseModel.fromJson(Map<String, dynamic> json) =>
      _$IncidenciaTrasladoSupabaseModelFromJson(json);

  /// Select con el traslado y el paciente embebidos
  static const String selectConTraslado = '*, traslados('
      'codigo, fecha, hora_programada, tipo_traslado, estado, origen, destino, '
      'matricula_vehiculo, id_servicio, '
      'pacientes(nombre, primer_apellido, segundo_apellido, telefono_movil, telefono_fijo, '
      'emergencia1_nombre, emergencia1_telefono, emergencia2_nombre, emergencia2_telefono))';

  final String id;
  @JsonKey(name: 'traslado_id')
  final String trasladoId;
  @JsonKey(name: 'motivo_id')
  final String? motivoId;
  @JsonKey(name: 'motivo_codigo')
  final String motivoCodigo;
  final String mensaje;
  @JsonKey(name: 'nota_conductor')
  final String? notaConductor;
  @JsonKey(name: 'reportado_por')
  final String reportadoPor;
  @JsonKey(name: 'reportado_por_nombre')
  final String reportadoPorNombre;
  final Map<String, dynamic>? ubicacion;
  @JsonKey(name: 'estado_traslado')
  final String? estadoTraslado;
  @JsonKey(name: 'fecha_reporte')
  final DateTime fechaReporte;
  final String estado;
  final String? resolucion;
  @JsonKey(name: 'respuesta_coordinacion')
  final String? respuestaCoordinacion;
  final List<dynamic>? respuestas;
  final List<dynamic>? actualizaciones;
  @JsonKey(name: 'traslados_afectados')
  final List<dynamic>? trasladosAfectados;
  @JsonKey(name: 'fecha_atendida')
  final DateTime? fechaAtendida;
  @JsonKey(name: 'resuelta_por_nombre')
  final String? resueltaPorNombre;
  @JsonKey(name: 'fecha_resolucion')
  final DateTime? fechaResolucion;
  @JsonKey(name: 'traslados')
  final Map<String, dynamic>? traslado;

  /// `conductor` | `coordinacion`
  final String? origen;

  /// Foto de los traslados antes de la resolución (solo se usa para saber si es revertible)
  @JsonKey(name: 'estado_previo')
  final List<dynamic>? estadoPrevio;

  IncidenciaTrasladoEntity toEntity() {
    return IncidenciaTrasladoEntity(
      id: id,
      trasladoId: trasladoId,
      motivoId: motivoId,
      motivoCodigo: motivoCodigo,
      mensaje: mensaje,
      notaConductor: notaConductor,
      reportadoPor: reportadoPor,
      reportadoPorNombre: reportadoPorNombre,
      ubicacion: ubicacion == null ? null : UbicacionEntity.fromJson(ubicacion!),
      estadoTraslado: estadoTraslado,
      fechaReporte: fechaReporte.toLocal(),
      estado: EstadoIncidenciaTraslado.fromValue(estado),
      resolucion: ResolucionIncidenciaTraslado.fromValue(resolucion),
      respuestaCoordinacion: respuestaCoordinacion,
      respuestas: (respuestas ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(_respuesta)
          .toList(),
      actualizaciones: (actualizaciones ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(_actualizacion)
          .toList(),
      trasladosAfectados: (trasladosAfectados ?? const <dynamic>[]).map((dynamic e) => '$e').toList(),
      fechaAtendida: fechaAtendida?.toLocal(),
      resueltaPorNombre: resueltaPorNombre,
      fechaResolucion: fechaResolucion?.toLocal(),
      traslado: traslado == null ? null : _resumen(traslado!),
      registradaPorCoordinacion: origen == 'coordinacion',
      tieneEstadoPrevio: estadoPrevio?.isNotEmpty ?? false,
    );
  }

  static RespuestaIncidenciaTraslado _respuesta(Map<String, dynamic> json) {
    return RespuestaIncidenciaTraslado(
      fecha: DateTime.tryParse('${json['fecha']}')?.toLocal() ?? DateTime.now(),
      resolucion: ResolucionIncidenciaTraslado.fromValue(json['resolucion'] as String?),
      mensaje: json['mensaje'] as String?,
      usuarioNombre: json['usuario_nombre'] as String?,
      nuevaHora: json['nueva_hora'] as String?,
    );
  }

  static ActualizacionIncidenciaTraslado _actualizacion(Map<String, dynamic> json) {
    return ActualizacionIncidenciaTraslado(
      fecha: DateTime.tryParse('${json['fecha']}')?.toLocal() ?? DateTime.now(),
      mensajeAnterior: (json['mensaje_anterior'] as String?) ?? '',
      notaAnterior: json['nota_anterior'] as String?,
      usuarioNombre: json['usuario_nombre'] as String?,
      porCoordinacion: json['por_coordinacion'] == true,
    );
  }

  static IncidenciaTrasladoResumen _resumen(Map<String, dynamic> json) {
    final Map<String, dynamic>? paciente = json['pacientes'] as Map<String, dynamic>?;
    final String? hora = json['hora_programada'] as String?;
    return IncidenciaTrasladoResumen(
      codigo: json['codigo'] as String?,
      fecha: DateTime.tryParse('${json['fecha']}'),
      horaProgramada: hora != null && hora.length >= 5 ? hora.substring(0, 5) : hora,
      tipoTraslado: json['tipo_traslado'] as String?,
      estado: json['estado'] as String?,
      origen: json['origen'] as String?,
      destino: json['destino'] as String?,
      matriculaVehiculo: json['matricula_vehiculo'] as String?,
      idServicio: json['id_servicio'] as String?,
      pacienteNombre: paciente == null ? null : _nombrePaciente(paciente),
      telefonos: paciente == null ? const <TelefonoContacto>[] : _telefonos(paciente),
    );
  }

  static String _nombrePaciente(Map<String, dynamic> p) {
    return <Object?>[p['nombre'], p['primer_apellido'], p['segundo_apellido']]
        .whereType<String>()
        .where((String s) => s.trim().isNotEmpty)
        .join(' ')
        .toUpperCase();
  }

  static List<TelefonoContacto> _telefonos(Map<String, dynamic> p) {
    final List<TelefonoContacto> lista = <TelefonoContacto>[];
    void add(String etiqueta, Object? numero) {
      final String n = '${numero ?? ''}'.trim();
      if (n.isNotEmpty && !lista.any((TelefonoContacto t) => t.numero == n)) {
        lista.add(TelefonoContacto(etiqueta: etiqueta, numero: n));
      }
    }

    add('Móvil paciente', p['telefono_movil']);
    add('Fijo paciente', p['telefono_fijo']);
    add((p['emergencia1_nombre'] as String?) ?? 'Contacto 1', p['emergencia1_telefono']);
    add((p['emergencia2_nombre'] as String?) ?? 'Contacto 2', p['emergencia2_telefono']);
    return lista;
  }
}
