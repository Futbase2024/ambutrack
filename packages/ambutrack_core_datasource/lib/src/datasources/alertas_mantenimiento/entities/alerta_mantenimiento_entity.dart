import 'package:equatable/equatable.dart';

/// Tipo de alerta de mantenimiento de flota
enum TipoAlertaMantenimiento {
  itv('itv', 'ITV'),
  seguro('seguro', 'Seguro'),
  homologacion('homologacion', 'Homologación'),
  mantenimientoVehiculo('mantenimiento_vehiculo', 'Mantenimiento vehículo'),
  mantenimientoProgramado('mantenimiento_programado', 'Mantenimiento programado'),
  ordenAbierta('orden_abierta', 'Orden en taller'),
  repuestoPendiente('repuesto_pendiente', 'Repuesto pendiente');

  const TipoAlertaMantenimiento(this.value, this.displayName);

  final String value;
  final String displayName;

  static TipoAlertaMantenimiento fromString(String? value) => TipoAlertaMantenimiento.values.firstWhere(
        (TipoAlertaMantenimiento e) => e.value == value,
        orElse: () => TipoAlertaMantenimiento.itv,
      );
}

/// Severidad de una alerta de mantenimiento (el orden del enum es de mayor a menor)
enum SeveridadAlertaMantenimiento {
  critica('critica', 'Crítica'),
  aviso('aviso', 'Aviso'),
  info('info', 'Información');

  const SeveridadAlertaMantenimiento(this.value, this.displayName);

  final String value;
  final String displayName;

  static SeveridadAlertaMantenimiento fromString(String? value) => SeveridadAlertaMantenimiento.values.firstWhere(
        (SeveridadAlertaMantenimiento e) => e.value == value,
        orElse: () => SeveridadAlertaMantenimiento.info,
      );
}

/// Estado de gestión de una alerta
enum EstadoAlertaMantenimiento {
  activa('activa', 'Pendiente'),
  vista('vista', 'Vista'),
  pospuesta('pospuesta', 'Pospuesta'),
  resuelta('resuelta', 'Resuelta');

  const EstadoAlertaMantenimiento(this.value, this.displayName);

  final String value;
  final String displayName;

  static EstadoAlertaMantenimiento fromString(String? value) => EstadoAlertaMantenimiento.values.firstWhere(
        (EstadoAlertaMantenimiento e) => e.value == value,
        orElse: () => EstadoAlertaMantenimiento.activa,
      );
}

/// Alerta de mantenimiento de flota (tabla `talertas_mantenimiento`).
///
/// La calcula y mantiene la BD (`fn_refrescar_alertas_mantenimiento`); el
/// usuario solo cambia su estado de gestión (vista, pospuesta, nota).
class AlertaMantenimientoEntity extends Equatable {
  const AlertaMantenimientoEntity({
    required this.id,
    required this.tipo,
    required this.severidad,
    required this.estado,
    required this.detalle,
    required this.dias,
    required this.esPlazo,
    required this.primeraDeteccion,
    this.vehiculoId,
    this.vehiculoMatricula,
    this.entidadId,
    this.fechaLimite,
    this.datos = const <String, String>{},
    this.pospuestaHasta,
    this.nota,
    this.gestionadaPor,
    this.gestionadaPorNombre,
    this.gestionadaAt,
    this.ultimaDeteccion,
    this.resueltaAt,
  });

  final String id;
  final TipoAlertaMantenimiento tipo;
  final SeveridadAlertaMantenimiento severidad;
  final EstadoAlertaMantenimiento estado;
  final String detalle;

  /// Si [esPlazo]: días hasta la fecha límite (negativo = vencida).
  /// Si no: días transcurridos (en taller, esperando repuesto...).
  final int dias;
  final bool esPlazo;
  final String? vehiculoId;
  final String? vehiculoMatricula;

  /// Orden, repuesto o mantenimiento que origina la alerta (en las de vehículo, el propio vehículo)
  final String? entidadId;
  final DateTime? fechaLimite;

  /// Datos adicionales para la ficha (etiqueta → valor)
  final Map<String, String> datos;
  final DateTime? pospuestaHasta;
  final String? nota;
  final String? gestionadaPor;
  final String? gestionadaPorNombre;
  final DateTime? gestionadaAt;
  final DateTime primeraDeteccion;
  final DateTime? ultimaDeteccion;
  final DateTime? resueltaAt;

  /// La alerta sigue abierta (no resuelta)
  bool get abierta => estado != EstadoAlertaMantenimiento.resuelta;

  /// Texto de días: "Vencida hace 3 d", "Vence hoy", "En 12 d", "9 d"
  String get diasTexto {
    if (!esPlazo) {
      return '$dias d';
    }
    if (dias < 0) {
      return 'Vencida hace ${-dias} d';
    }
    return dias == 0 ? 'Vence hoy' : 'En $dias d';
  }

  /// Valor de orden por urgencia (menor = más urgente)
  int get urgencia => esPlazo ? dias : -dias;

  @override
  List<Object?> get props => <Object?>[
        id,
        tipo,
        severidad,
        estado,
        detalle,
        dias,
        esPlazo,
        vehiculoId,
        vehiculoMatricula,
        entidadId,
        fechaLimite,
        datos,
        pospuestaHasta,
        nota,
        gestionadaPor,
        gestionadaPorNombre,
        gestionadaAt,
        primeraDeteccion,
        ultimaDeteccion,
        resueltaAt,
      ];
}
