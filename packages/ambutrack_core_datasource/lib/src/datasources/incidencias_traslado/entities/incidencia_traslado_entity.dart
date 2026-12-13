import 'package:equatable/equatable.dart';

import '../../traslados/entities/ubicacion_entity.dart';
import 'incidencia_traslado_enums.dart';

/// Incidencia de servicio reportada por el conductor (tabla `traslados_incidencias`)
class IncidenciaTrasladoEntity extends Equatable {
  const IncidenciaTrasladoEntity({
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
    this.respuestas = const <RespuestaIncidenciaTraslado>[],
    this.actualizaciones = const <ActualizacionIncidenciaTraslado>[],
    this.trasladosAfectados = const <String>[],
    this.fechaAtendida,
    this.resueltaPorNombre,
    this.fechaResolucion,
    this.traslado,
    this.registradaPorCoordinacion = false,
    this.tieneEstadoPrevio = false,
  });

  final String id;
  final String trasladoId;
  final String? motivoId;
  final String motivoCodigo;

  /// Texto del mensaje predefinido (copiado al reportar)
  final String mensaje;
  final String? notaConductor;

  /// ID de `tpersonal` del conductor que la reportó
  final String reportadoPor;

  /// Nombre en MAYÚSCULAS
  final String reportadoPorNombre;
  final UbicacionEntity? ubicacion;

  /// Estado del traslado en el momento del reporte (p. ej. `en_origen`)
  final String? estadoTraslado;
  final DateTime fechaReporte;

  final EstadoIncidenciaTraslado estado;
  final ResolucionIncidenciaTraslado? resolucion;

  /// Último mensaje de coordinación al conductor
  final String? respuestaCoordinacion;

  /// Historial completo de respuestas de coordinación
  final List<RespuestaIncidenciaTraslado> respuestas;

  /// Ediciones del conductor (versiones anteriores del mensaje/nota)
  final List<ActualizacionIncidenciaTraslado> actualizaciones;
  final List<String> trasladosAfectados;
  final DateTime? fechaAtendida;
  final String? resueltaPorNombre;
  final DateTime? fechaResolucion;

  /// Datos del traslado embebidos (solo en consultas de coordinación)
  final IncidenciaTrasladoResumen? traslado;

  /// `true` si la registró coordinación (p. ej. aviso telefónico) y no el conductor
  final bool registradaPorCoordinacion;

  /// `true` si se guardó la foto del traslado antes de la resolución (revertible)
  final bool tieneEstadoPrevio;

  bool get pendiente => estado.pendiente;

  /// Coordinación puede cerrarla como registrada por error: pendiente o
  /// resuelta sin efecto sobre el traslado
  bool get admiteMarcarError =>
      pendiente ||
      resolucion == ResolucionIncidenciaTraslado.continuar ||
      resolucion == ResolucionIncidenciaTraslado.localizadoPorConductor;

  /// Resuelta con una decisión que cambió el traslado
  bool get decisionCambioTraslado => !pendiente && (resolucion?.cambiaTraslado ?? false);

  /// Se puede revertir (cambió el traslado y hay foto previa)
  bool get revertible => decisionCambioTraslado && tieneEstadoPrevio;

  /// Minutos transcurridos desde el reporte
  int minutosDesdeReporte([DateTime? ahora]) =>
      (ahora ?? DateTime.now()).difference(fechaReporte).inMinutes;

  @override
  List<Object?> get props => <Object?>[
        id,
        trasladoId,
        motivoId,
        motivoCodigo,
        mensaje,
        notaConductor,
        reportadoPor,
        reportadoPorNombre,
        ubicacion,
        estadoTraslado,
        fechaReporte,
        estado,
        resolucion,
        respuestaCoordinacion,
        respuestas,
        actualizaciones,
        trasladosAfectados,
        fechaAtendida,
        resueltaPorNombre,
        fechaResolucion,
        traslado,
        registradaPorCoordinacion,
        tieneEstadoPrevio,
      ];
}

/// Una respuesta de coordinación dentro del historial de la incidencia
class RespuestaIncidenciaTraslado extends Equatable {
  const RespuestaIncidenciaTraslado({
    required this.fecha,
    required this.resolucion,
    this.mensaje,
    this.usuarioNombre,
    this.nuevaHora,
  });

  final DateTime fecha;
  final ResolucionIncidenciaTraslado? resolucion;
  final String? mensaje;
  final String? usuarioNombre;

  /// `HH:mm` si la resolución fue reprogramar
  final String? nuevaHora;

  @override
  List<Object?> get props => <Object?>[fecha, resolucion, mensaje, usuarioNombre, nuevaHora];
}

/// Versión anterior de la incidencia antes de una edición (conductor o coordinación)
class ActualizacionIncidenciaTraslado extends Equatable {
  const ActualizacionIncidenciaTraslado({
    required this.fecha,
    required this.mensajeAnterior,
    this.notaAnterior,
    this.usuarioNombre,
    this.porCoordinacion = false,
  });

  /// Momento de la edición
  final DateTime fecha;
  final String mensajeAnterior;
  final String? notaAnterior;

  /// Quién editó (MAYÚSCULAS)
  final String? usuarioNombre;

  /// `true` si la editó coordinación desde la web
  final bool porCoordinacion;

  @override
  List<Object?> get props => <Object?>[fecha, mensajeAnterior, notaAnterior, usuarioNombre, porCoordinacion];
}

/// Datos del traslado y del paciente que coordinación necesita para gestionar
class IncidenciaTrasladoResumen extends Equatable {
  const IncidenciaTrasladoResumen({
    this.codigo,
    this.fecha,
    this.horaProgramada,
    this.tipoTraslado,
    this.estado,
    this.origen,
    this.destino,
    this.matriculaVehiculo,
    this.idServicio,
    this.pacienteNombre,
    this.telefonos = const <TelefonoContacto>[],
  });

  final String? codigo;
  final DateTime? fecha;

  /// `HH:mm`
  final String? horaProgramada;

  /// `ida` / `vuelta`
  final String? tipoTraslado;

  /// Estado ACTUAL del traslado
  final String? estado;
  final String? origen;
  final String? destino;
  final String? matriculaVehiculo;
  final String? idServicio;
  final String? pacienteNombre;
  final List<TelefonoContacto> telefonos;

  bool get esIda => tipoTraslado == 'ida';

  @override
  List<Object?> get props => <Object?>[
        codigo,
        fecha,
        horaProgramada,
        tipoTraslado,
        estado,
        origen,
        destino,
        matriculaVehiculo,
        idServicio,
        pacienteNombre,
        telefonos,
      ];
}

/// Teléfono de contacto (paciente o familiar)
class TelefonoContacto extends Equatable {
  const TelefonoContacto({required this.etiqueta, required this.numero});

  final String etiqueta;
  final String numero;

  @override
  List<Object?> get props => <Object?>[etiqueta, numero];
}
