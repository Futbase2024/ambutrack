import 'package:json_annotation/json_annotation.dart';

import '../../motivos_traslado/entities/motivo_traslado_entity.dart';
import '../../motivos_traslado/models/motivo_traslado_supabase_model.dart';
import '../../pacientes/entities/paciente_entity.dart';
import '../../pacientes/models/paciente_supabase_model.dart';
import '../entities/traslado_datos_servicio_entity.dart';
import '../entities/traslado_entity.dart';

part 'traslado_supabase_model.g.dart';

/// Helper para parsear DateTime como UTC desde Supabase
/// Supabase devuelve timestamps sin 'Z', lo que causa que DateTime.parse()
/// los interprete como hora local. Esta función fuerza UTC.
DateTime? _parseAsUtc(String? dateStr) {
  if (dateStr == null) return null;
  // Si ya tiene 'Z', parsear normalmente
  if (dateStr.endsWith('Z')) return DateTime.parse(dateStr);
  // Si no tiene 'Z', agregarlo para forzar UTC
  return DateTime.parse('${dateStr}Z');
}

/// Horas de los estados del traslado (fecha_enviado, fecha_en_origen, ...).
/// La app las guarda como hora LOCAL (`DateTime.now().toIso8601String()`) en
/// columnas `timestamp without time zone`, así que se leen como hora local.
/// Leerlas como UTC las desplazaba (p. ej. 1 h en invierno en España).
DateTime? _parseHoraLocal(String? dateStr) {
  if (dateStr == null) return null;
  final DateTime d = DateTime.parse(dateStr);
  return d.isUtc ? d.toLocal() : d;
}

/// Modelo de datos para Traslados desde/hacia Supabase
/// DTO con serialización JSON automática
@JsonSerializable(explicitToJson: true)
class TrasladoSupabaseModel {
  const TrasladoSupabaseModel({
    required this.id,
    this.codigo,
    this.idServicioRecurrente,
    this.idServicio,
    this.idMotivoTraslado,
    this.motivoTraslado,
    this.idPaciente,
    this.paciente,
    this.tipoTraslado,
    this.fecha,
    this.horaProgramada,
    this.horaCita,
    this.rutaOrdenRecogida,
    this.rutaOrdenEntrega,
    this.rutaHoraEstimada,
    this.estado,
    this.idPersonalConductor,
    this.idPersonalEnfermero,
    this.idPersonalMedico,
    this.idVehiculo,
    this.matriculaVehiculo,
    this.tipoOrigen,
    this.origen,
    this.tipoDestino,
    this.destino,
    this.kmInicio,
    this.kmFin,
    this.kmTotales,
    this.observaciones,
    this.observacionesInternas,
    this.motivoCancelacion,
    this.motivoNoRealizacion,
    this.duracionEstimadaMinutos,
    this.duracionRealMinutos,
    this.prioridad,
    this.fechaEnviado,
    this.fechaRecibidoConductor,
    this.fechaEnOrigen,
    this.ubicacionEnOrigen,
    this.fechaSaliendoOrigen,
    this.ubicacionSaliendoOrigen,
    this.fechaEnTransito,
    this.ubicacionEnTransito,
    this.fechaEnDestino,
    this.ubicacionEnDestino,
    this.fechaFinalizado,
    this.ubicacionFinalizado,
    this.fechaCancelado,
    this.fechaSuspendido,
    this.fechaNoRealizado,
    this.idUsuarioAsignacion,
    this.fechaAsignacion,
    this.idUsuarioEnvio,
    this.fechaEnvio,
    this.idUsuarioCancelacion,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
    this.requiereSillaRuedas,
    this.requiereCamilla,
    this.requiereAyuda,
    this.requiereAcompanante,
    this.modoTraslado,
    this.numAcompanantes,
    this.contratoId,
    this.observacionesMedicas,
    this.idTipoAmbulancia,
    this.origenUbicacionCentro,
    this.destinoUbicacionCentro,
    this.servicio,
  });

  final String id;
  final String? codigo; // Nullable - puede no tener código generado

  @JsonKey(name: 'id_servicio_recurrente')
  final String? idServicioRecurrente;

  @JsonKey(name: 'id_servicio')
  final String? idServicio;

  @JsonKey(name: 'id_motivo_traslado')
  final String? idMotivoTraslado;

  /// Motivo de traslado embebido (cargado cuando se hace JOIN con tmotivos_traslado)
  @JsonKey(name: 'tmotivos_traslado', includeToJson: false) // sin columna en traslados (solo lectura)
  final Map<String, dynamic>? motivoTraslado;

  @JsonKey(name: 'id_paciente')
  final String? idPaciente;

  /// Paciente embebido (cargado cuando se hace JOIN con pacientes)
  @JsonKey(name: 'pacientes', includeToJson: false) // sin columna en traslados (solo lectura)
  final Map<String, dynamic>? paciente;

  @JsonKey(name: 'tipo_traslado')
  final String? tipoTraslado; // Nullable - puede no especificarse

  final String? fecha; // Nullable - puede no tener fecha

  @JsonKey(name: 'hora_programada')
  final String? horaProgramada; // Nullable - puede no tener hora programada

  // Solo lectura: los escriben los triggers (cita) y fn_guardar_ruta_compartida (ruta)
  @JsonKey(name: 'hora_cita', includeToJson: false)
  final String? horaCita;

  @JsonKey(name: 'ruta_orden_recogida', includeToJson: false)
  final int? rutaOrdenRecogida;

  @JsonKey(name: 'ruta_orden_entrega', includeToJson: false)
  final int? rutaOrdenEntrega;

  @JsonKey(name: 'ruta_hora_estimada', includeToJson: false)
  final String? rutaHoraEstimada;

  final String? estado; // Nullable - puede no tener estado inicial

  @JsonKey(name: 'id_conductor')
  final String? idPersonalConductor;

  @JsonKey(name: 'id_personal_enfermero', includeToJson: false) // sin columna en traslados (solo lectura)
  final String? idPersonalEnfermero;

  @JsonKey(name: 'id_personal_medico', includeToJson: false) // sin columna en traslados (solo lectura)
  final String? idPersonalMedico;

  @JsonKey(name: 'id_vehiculo')
  final String? idVehiculo;

  @JsonKey(name: 'matricula_vehiculo')
  final String? matriculaVehiculo;

  @JsonKey(name: 'tipo_origen')
  final String? tipoOrigen;

  final String? origen;

  @JsonKey(name: 'tipo_destino')
  final String? tipoDestino;

  final String? destino;

  @JsonKey(name: 'km_inicio', includeToJson: false) // sin columna en traslados (solo lectura)
  final double? kmInicio;

  @JsonKey(name: 'km_fin', includeToJson: false) // sin columna en traslados (solo lectura)
  final double? kmFin;

  @JsonKey(name: 'km_totales', includeToJson: false) // sin columna en traslados (solo lectura)
  final double? kmTotales;

  final String? observaciones;

  @JsonKey(name: 'observaciones_internas', includeToJson: false) // sin columna en traslados (solo lectura)
  final String? observacionesInternas;

  @JsonKey(name: 'motivo_cancelacion')
  final String? motivoCancelacion;

  @JsonKey(name: 'motivo_no_realizacion', includeToJson: false) // sin columna en traslados (solo lectura)
  final String? motivoNoRealizacion;

  @JsonKey(name: 'duracion_estimada_minutos', includeToJson: false) // sin columna en traslados (solo lectura)
  final int? duracionEstimadaMinutos;

  @JsonKey(name: 'duracion_real_minutos', includeToJson: false) // sin columna en traslados (solo lectura)
  final int? duracionRealMinutos;

  final int? prioridad;

  // CRONAS (timestamps)
  @JsonKey(name: 'fecha_enviado')
  final String? fechaEnviado;

  @JsonKey(name: 'fecha_recibido_conductor')
  final String? fechaRecibidoConductor;

  @JsonKey(name: 'fecha_en_origen')
  final String? fechaEnOrigen;

  @JsonKey(name: 'ubicacion_en_origen')
  final Map<String, dynamic>? ubicacionEnOrigen; // JSONB

  @JsonKey(name: 'fecha_saliendo_origen')
  final String? fechaSaliendoOrigen;

  @JsonKey(name: 'ubicacion_saliendo_origen')
  final Map<String, dynamic>? ubicacionSaliendoOrigen; // JSONB

  @JsonKey(name: 'fecha_en_transito', includeToJson: false) // sin columna en traslados (solo lectura)
  final String? fechaEnTransito;

  @JsonKey(name: 'ubicacion_en_transito', includeToJson: false) // sin columna en traslados (solo lectura)
  final Map<String, dynamic>? ubicacionEnTransito; // JSONB

  @JsonKey(name: 'fecha_en_destino')
  final String? fechaEnDestino;

  @JsonKey(name: 'ubicacion_en_destino')
  final Map<String, dynamic>? ubicacionEnDestino; // JSONB

  @JsonKey(name: 'fecha_finalizado')
  final String? fechaFinalizado;

  @JsonKey(name: 'ubicacion_finalizado')
  final Map<String, dynamic>? ubicacionFinalizado; // JSONB

  @JsonKey(name: 'fecha_cancelacion')
  final String? fechaCancelado;

  @JsonKey(name: 'fecha_suspendido')
  final String? fechaSuspendido;

  @JsonKey(name: 'fecha_no_realizado')
  final String? fechaNoRealizado;

  // AUDITORÍA DE ASIGNACIÓN
  @JsonKey(name: 'usuario_asignacion')
  final String? idUsuarioAsignacion;

  @JsonKey(name: 'fecha_asignacion')
  final String? fechaAsignacion;

  @JsonKey(name: 'usuario_envio')
  final String? idUsuarioEnvio;

  @JsonKey(name: 'fecha_envio', includeToJson: false) // sin columna en traslados (solo lectura)
  final String? fechaEnvio;

  @JsonKey(name: 'usuario_cancelacion')
  final String? idUsuarioCancelacion;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'created_by')
  final String? createdBy;

  @JsonKey(name: 'updated_by')
  final String? updatedBy;

  // REQUISITOS DEL SERVICIO (campos denormalizados)
  @JsonKey(name: 'requiere_silla_ruedas')
  final bool? requiereSillaRuedas;

  @JsonKey(name: 'requiere_camilla')
  final bool? requiereCamilla;

  @JsonKey(name: 'requiere_ayuda')
  final bool? requiereAyuda;

  @JsonKey(name: 'requiere_acompanante')
  final bool? requiereAcompanante;

  // Los rellena la BD (herencia del servicio): no se envían al guardar
  @JsonKey(name: 'modo_traslado', includeToJson: false)
  final String? modoTraslado;

  @JsonKey(name: 'num_acompanantes', includeToJson: false)
  final int? numAcompanantes;

  @JsonKey(name: 'contrato_id', includeToJson: false)
  final String? contratoId;

  // SOLO LECTURA (detalle): no se envían al guardar para no pisar valores
  @JsonKey(name: 'observaciones_medicas', includeToJson: false)
  final String? observacionesMedicas;

  @JsonKey(name: 'tipo_ambulancia', includeToJson: false)
  final String? idTipoAmbulancia;

  @JsonKey(name: 'origen_ubicacion_centro', includeToJson: false)
  final String? origenUbicacionCentro;

  @JsonKey(name: 'destino_ubicacion_centro', includeToJson: false)
  final String? destinoUbicacionCentro;

  /// Cabecera del servicio embebida (JOIN `servicios` vía `id_servicio`)
  @JsonKey(name: 'servicios', includeToJson: false)
  final Map<String, dynamic>? servicio;

  /// Deserialización desde JSON (Supabase → Model)
  factory TrasladoSupabaseModel.fromJson(Map<String, dynamic> json) =>
      _$TrasladoSupabaseModelFromJson(json);

  /// Serialización a JSON (Model → Supabase)
  Map<String, dynamic> toJson() => _$TrasladoSupabaseModelToJson(this);

  /// Conversión desde Entity (Domain → Model)
  factory TrasladoSupabaseModel.fromEntity(TrasladoEntity entity) {
    return TrasladoSupabaseModel(
      id: entity.id,
      codigo: entity.codigo,
      idServicioRecurrente: entity.idServicioRecurrente,
      idServicio: entity.idServicio,
      idMotivoTraslado: entity.idMotivoTraslado,
      // No se envía motivoTraslado embebido a Supabase (solo se lee)
      motivoTraslado: null,
      idPaciente: entity.idPaciente,
      // No se envía paciente embebido a Supabase (solo se lee)
      paciente: null,
      tipoTraslado: entity.tipoTraslado,
      fecha: entity.fecha?.toIso8601String().split('T').first,
      horaProgramada: entity.horaProgramada != null ? _formatTime(entity.horaProgramada!) : null,
      estado: entity.estado,
      idPersonalConductor: entity.idPersonalConductor,
      idPersonalEnfermero: entity.idPersonalEnfermero,
      idPersonalMedico: entity.idPersonalMedico,
      idVehiculo: entity.idVehiculo,
      matriculaVehiculo: entity.matriculaVehiculo,
      tipoOrigen: entity.tipoOrigen,
      origen: entity.origen,
      tipoDestino: entity.tipoDestino,
      destino: entity.destino,
      kmInicio: entity.kmInicio,
      kmFin: entity.kmFin,
      kmTotales: entity.kmTotales,
      observaciones: entity.observaciones,
      observacionesInternas: entity.observacionesInternas,
      motivoCancelacion: entity.motivoCancelacion,
      motivoNoRealizacion: entity.motivoNoRealizacion,
      duracionEstimadaMinutos: entity.duracionEstimadaMinutos,
      duracionRealMinutos: entity.duracionRealMinutos,
      prioridad: entity.prioridad,
      fechaEnviado: entity.fechaEnviado?.toIso8601String(),
      fechaRecibidoConductor: entity.fechaRecibidoConductor?.toIso8601String(),
      fechaEnOrigen: entity.fechaEnOrigen?.toIso8601String(),
      ubicacionEnOrigen: entity.ubicacionEnOrigen,
      fechaSaliendoOrigen: entity.fechaSaliendoOrigen?.toIso8601String(),
      ubicacionSaliendoOrigen: entity.ubicacionSaliendoOrigen,
      fechaEnTransito: entity.fechaEnTransito?.toIso8601String(),
      ubicacionEnTransito: entity.ubicacionEnTransito,
      fechaEnDestino: entity.fechaEnDestino?.toIso8601String(),
      ubicacionEnDestino: entity.ubicacionEnDestino,
      fechaFinalizado: entity.fechaFinalizado?.toIso8601String(),
      ubicacionFinalizado: entity.ubicacionFinalizado,
      fechaCancelado: entity.fechaCancelado?.toIso8601String(),
      fechaSuspendido: entity.fechaSuspendido?.toIso8601String(),
      fechaNoRealizado: entity.fechaNoRealizado?.toIso8601String(),
      idUsuarioAsignacion: entity.idUsuarioAsignacion,
      fechaAsignacion: entity.fechaAsignacion?.toIso8601String(),
      idUsuarioEnvio: entity.idUsuarioEnvio,
      fechaEnvio: entity.fechaEnvio?.toIso8601String(),
      idUsuarioCancelacion: entity.idUsuarioCancelacion,
      createdAt: entity.createdAt?.toIso8601String(),
      updatedAt: entity.updatedAt?.toIso8601String(),
      createdBy: entity.createdBy,
      updatedBy: entity.updatedBy,
      requiereSillaRuedas: entity.requiereSillaRuedas,
      requiereCamilla: entity.requiereCamilla,
      requiereAyuda: entity.requiereAyuda,
      requiereAcompanante: entity.requiereAcompanante,
      modoTraslado: entity.modoTraslado,
      numAcompanantes: entity.numAcompanantes,
      contratoId: entity.contratoId,
      observacionesMedicas: entity.observacionesMedicas,
      idTipoAmbulancia: entity.idTipoAmbulancia,
      origenUbicacionCentro: entity.origenUbicacionCentro,
      destinoUbicacionCentro: entity.destinoUbicacionCentro,
    );
  }

  /// Conversión a Entity (Model → Domain)
  TrasladoEntity toEntity() {
    // Convertir paciente embebido si existe
    PacienteEntity? pacienteEntity;
    if (paciente != null) {
      try {
        pacienteEntity = PacienteSupabaseModel.fromJson(paciente!).toEntity();
      } catch (_) {
        // Si falla la conversión, dejarlo como null
        pacienteEntity = null;
      }
    }

    // Convertir motivo de traslado embebido si existe
    MotivoTrasladoEntity? motivoTrasladoEntity;
    if (motivoTraslado != null) {
      try {
        motivoTrasladoEntity = MotivoTrasladoSupabaseModel.fromJson(motivoTraslado!).toEntity();
      } catch (_) {
        // Si falla la conversión, dejarlo como null
        motivoTrasladoEntity = null;
      }
    }

    return TrasladoEntity(
      id: id,
      codigo: codigo,
      idServicioRecurrente: idServicioRecurrente,
      idServicio: idServicio,
      idMotivoTraslado: idMotivoTraslado,
      motivoTraslado: motivoTrasladoEntity,
      idPaciente: idPaciente,
      paciente: pacienteEntity,
      tipoTraslado: tipoTraslado,
      fecha: fecha != null ? DateTime.parse(fecha!) : null,
      horaProgramada: horaProgramada != null ? _parseTime(horaProgramada!) : null,
      horaCita: horaCita != null ? _parseTime(horaCita!) : null,
      rutaOrdenRecogida: rutaOrdenRecogida,
      rutaOrdenEntrega: rutaOrdenEntrega,
      rutaHoraEstimada: rutaHoraEstimada != null ? _parseTime(rutaHoraEstimada!) : null,
      estado: estado,
      idPersonalConductor: idPersonalConductor,
      idPersonalEnfermero: idPersonalEnfermero,
      idPersonalMedico: idPersonalMedico,
      idVehiculo: idVehiculo,
      matriculaVehiculo: matriculaVehiculo,
      tipoOrigen: tipoOrigen,
      origen: origen,
      tipoDestino: tipoDestino,
      destino: destino,
      kmInicio: kmInicio,
      kmFin: kmFin,
      kmTotales: kmTotales,
      observaciones: observaciones,
      observacionesInternas: observacionesInternas,
      motivoCancelacion: motivoCancelacion,
      motivoNoRealizacion: motivoNoRealizacion,
      duracionEstimadaMinutos: duracionEstimadaMinutos,
      duracionRealMinutos: duracionRealMinutos,
      prioridad: prioridad ?? 5,
      fechaEnviado: _parseHoraLocal(fechaEnviado),
      fechaRecibidoConductor: _parseHoraLocal(fechaRecibidoConductor),
      fechaEnOrigen: _parseHoraLocal(fechaEnOrigen),
      ubicacionEnOrigen: ubicacionEnOrigen,
      fechaSaliendoOrigen: _parseHoraLocal(fechaSaliendoOrigen),
      ubicacionSaliendoOrigen: ubicacionSaliendoOrigen,
      fechaEnTransito: _parseHoraLocal(fechaEnTransito),
      ubicacionEnTransito: ubicacionEnTransito,
      fechaEnDestino: _parseHoraLocal(fechaEnDestino),
      ubicacionEnDestino: ubicacionEnDestino,
      fechaFinalizado: _parseHoraLocal(fechaFinalizado),
      ubicacionFinalizado: ubicacionFinalizado,
      fechaCancelado: _parseHoraLocal(fechaCancelado),
      fechaSuspendido: _parseHoraLocal(fechaSuspendido),
      fechaNoRealizado: _parseHoraLocal(fechaNoRealizado),
      idUsuarioAsignacion: idUsuarioAsignacion,
      fechaAsignacion: _parseHoraLocal(fechaAsignacion),
      idUsuarioEnvio: idUsuarioEnvio,
      fechaEnvio: _parseHoraLocal(fechaEnvio),
      idUsuarioCancelacion: idUsuarioCancelacion,
      createdAt: _parseAsUtc(createdAt),
      updatedAt: _parseAsUtc(updatedAt),
      createdBy: createdBy,
      updatedBy: updatedBy,
      requiereSillaRuedas: requiereSillaRuedas,
      requiereCamilla: requiereCamilla,
      requiereAyuda: requiereAyuda,
      requiereAcompanante: requiereAcompanante,
      modoTraslado: modoTraslado,
      numAcompanantes: numAcompanantes ?? 0,
      contratoId: contratoId,
      observacionesMedicas: observacionesMedicas,
      idTipoAmbulancia: idTipoAmbulancia,
      origenUbicacionCentro: origenUbicacionCentro,
      destinoUbicacionCentro: destinoUbicacionCentro,
      datosServicio: _datosServicio(servicio),
    );
  }

  /// Columnas de `servicios` que se embeben en las consultas de traslados
  static const String selectServicio =
      'servicios(requiere_vuelta, hora_recogida, hora_vuelta, tipo_recurrencia, observaciones, observaciones_medicas)';

  static TrasladoDatosServicioEntity? _datosServicio(Map<String, dynamic>? json) {
    if (json == null) return null;
    return TrasladoDatosServicioEntity(
      requiereVuelta: json['requiere_vuelta'] as bool?,
      horaRecogida: _horaCorta(json['hora_recogida'] as String?),
      horaVuelta: _horaCorta(json['hora_vuelta'] as String?),
      tipoRecurrencia: json['tipo_recurrencia'] as String?,
      observaciones: json['observaciones'] as String?,
      observacionesMedicas: json['observaciones_medicas'] as String?,
    );
  }

  /// '13:25:00' → '13:25'
  static String? _horaCorta(String? hora) {
    if (hora == null || hora.length < 5) return hora;
    return hora.substring(0, 5);
  }

  /// Helper para formatear TIME desde DateTime
  static String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    final second = dt.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  /// Helper para parsear TIME string a DateTime (solo hora)
  static DateTime _parseTime(String timeStr) {
    final parts = timeStr.split(':');
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
      parts.length > 2 ? int.parse(parts[2].split('.').first) : 0,
    );
  }
}
