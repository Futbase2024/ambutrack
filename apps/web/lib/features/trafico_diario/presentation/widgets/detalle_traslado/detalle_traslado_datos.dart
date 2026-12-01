import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_traslado_format.dart';
import 'package:intl/intl.dart';

/// Textos ya formateados que muestra el diálogo de detalles del traslado
class DetalleTrasladoDatos {
  const DetalleTrasladoDatos({
    required this.tipoTraslado,
    required this.esIda,
    required this.horaProgramada,
    required this.fechaTraslado,
    required this.estado,
    required this.prioridad,
    required this.paciente,
    required this.servicio,
    required this.ruta,
    required this.conductor,
    required this.matricula,
  });

  /// Calcula todos los textos a partir del traslado, su servicio y los catálogos
  factory DetalleTrasladoDatos.desde({
    required TrasladoEntity traslado,
    required ServicioEntity? servicio,
    required Map<String, String> localidadesPorId,
    required Map<String, String> personalPorId,
    required Map<String, String> localidadesPorNombreHospital,
  }) {
    final String tipoTraslado = (traslado.tipoTraslado ?? 'SIN TIPO').toUpperCase();
    final EstadoTraslado? estadoEnum = EstadoTraslado.fromValue(traslado.estado);
    final PacienteEntity? paciente = servicio?.paciente;

    return DetalleTrasladoDatos(
      tipoTraslado: tipoTraslado,
      esIda: tipoTraslado == 'IDA',
      horaProgramada: traslado.horaProgramada != null
          ? DateFormat('HH:mm').format(traslado.horaProgramada!)
          : 'Sin hora',
      fechaTraslado: traslado.fecha != null
          ? DateFormat('EEEE, d MMMM yyyy', 'es_ES').format(traslado.fecha!)
          : 'Sin fecha',
      estado: estadoEnum?.label ?? traslado.estado ?? 'Desconocido',
      prioridad: servicio?.prioridad ?? traslado.prioridad,
      paciente: DetallePacienteDatos.desde(paciente, localidadesPorId),
      servicio: DetalleServicioDatos.desde(servicio),
      ruta: DetalleRutaDatos.desde(
        traslado: traslado,
        servicio: servicio,
        localidadesPorId: localidadesPorId,
        localidadesPorNombreHospital: localidadesPorNombreHospital,
      ),
      conductor: traslado.idConductor != null
          ? (personalPorId[traslado.idConductor!] ?? traslado.conductorNombre ?? 'Sin asignar')
          : 'Sin asignar',
      matricula: traslado.matriculaVehiculo ?? traslado.vehiculoMatricula ?? 'Sin asignar',
    );
  }

  final String tipoTraslado;
  final bool esIda;
  final String horaProgramada;
  final String fechaTraslado;
  final String estado;
  final int prioridad;
  final DetallePacienteDatos paciente;
  final DetalleServicioDatos servicio;
  final DetalleRutaDatos ruta;
  final String conductor;
  final String matricula;
}

/// Datos del paciente formateados
class DetallePacienteDatos {
  const DetallePacienteDatos({
    required this.nombre,
    required this.documento,
    required this.edad,
    required this.sexo,
    required this.telefono,
    required this.direccion,
    required this.localidad,
    required this.numHistoria,
  });

  factory DetallePacienteDatos.desde(PacienteEntity? paciente, Map<String, String> localidadesPorId) {
    final String segundo = paciente?.segundoApellido != null ? ' ${paciente!.segundoApellido}' : '';
    return DetallePacienteDatos(
      nombre: paciente != null ? '${paciente.nombre} ${paciente.primerApellido}$segundo' : 'Sin paciente',
      documento: paciente != null ? '${paciente.tipoDocumento}: ${paciente.documento}' : '-',
      edad: paciente != null ? '${paciente.edad} años' : '-',
      sexo: paciente?.sexo ?? '-',
      telefono: paciente?.telefonoMovil ?? paciente?.telefonoFijo ?? '-',
      direccion: DetalleTrasladoFormat.direccionCompleta(paciente),
      localidad: paciente?.localidadId != null ? (localidadesPorId[paciente!.localidadId!] ?? '-') : '-',
      numHistoria: paciente?.numHistoria ?? '-',
    );
  }

  final String nombre;
  final String documento;
  final String edad;
  final String sexo;
  final String telefono;
  final String direccion;
  final String localidad;
  final String numHistoria;
}

/// Datos del servicio formateados
class DetalleServicioDatos {
  const DetalleServicioDatos({
    required this.motivoTraslado,
    required this.tipoRecurrencia,
    required this.tipoAmbulancia,
    required this.fechaInicio,
    required this.fechaFin,
    required this.horaRecogida,
    required this.horaVuelta,
    required this.requiereVuelta,
  });

  factory DetalleServicioDatos.desde(ServicioEntity? servicio) {
    return DetalleServicioDatos(
      // Usar motivo traslado del servicio (traslado solo tiene idMotivoTraslado)
      motivoTraslado: servicio?.motivoTraslado?.nombre ?? 'No especificado',
      tipoRecurrencia: DetalleTrasladoFormat.tipoRecurrencia(servicio?.tipoRecurrencia),
      tipoAmbulancia: servicio?.tipoAmbulancia ?? 'No especificado',
      fechaInicio: servicio?.fechaServicioInicio != null
          ? DateFormat('dd/MM/yyyy').format(servicio!.fechaServicioInicio!)
          : '-',
      fechaFin: servicio?.fechaServicioFin != null
          ? DateFormat('dd/MM/yyyy').format(servicio!.fechaServicioFin!)
          : '-',
      horaRecogida: servicio?.horaRecogida ?? '-',
      horaVuelta: servicio?.horaVuelta ?? '-',
      requiereVuelta: servicio?.requiereVuelta ?? false,
    );
  }

  final String motivoTraslado;
  final String tipoRecurrencia;
  final String tipoAmbulancia;
  final String fechaInicio;
  final String fechaFin;
  final String horaRecogida;
  final String horaVuelta;
  final bool requiereVuelta;
}

/// Datos de un extremo de la ruta (origen o destino)
class DetalleExtremoRuta {
  const DetalleExtremoRuta({
    required this.tipo,
    required this.detalle,
    required this.localidad,
    required this.ubicacion,
  });

  final String tipo;
  final String detalle;
  final String localidad;
  final String ubicacion;
}

/// Datos de la ruta (origen → destino)
class DetalleRutaDatos {
  const DetalleRutaDatos({required this.origen, required this.destino});

  factory DetalleRutaDatos.desde({
    required TrasladoEntity traslado,
    required ServicioEntity? servicio,
    required Map<String, String> localidadesPorId,
    required Map<String, String> localidadesPorNombreHospital,
  }) {
    final PacienteEntity? paciente = servicio?.paciente;
    return DetalleRutaDatos(
      origen: DetalleExtremoRuta(
        tipo: DetalleTrasladoFormat.tipoOrigenDestino(traslado.tipoOrigen),
        detalle: DetalleTrasladoFormat.origenDestinoDetalle(
          traslado.tipoOrigen,
          traslado.origen,
          servicio?.origenUbicacionCentro,
          paciente,
        ),
        localidad: DetalleTrasladoFormat.localidadParaTipo(
          tipo: traslado.tipoOrigen,
          valor: traslado.origen,
          paciente: paciente,
          localidadesPorId: localidadesPorId,
          localidadesPorNombreHospital: localidadesPorNombreHospital,
        ),
        ubicacion: servicio?.origenUbicacionCentro ?? '-',
      ),
      destino: DetalleExtremoRuta(
        tipo: DetalleTrasladoFormat.tipoOrigenDestino(traslado.tipoDestino),
        detalle: DetalleTrasladoFormat.origenDestinoDetalle(
          traslado.tipoDestino,
          traslado.destino,
          servicio?.destinoUbicacionCentro,
          paciente,
        ),
        localidad: DetalleTrasladoFormat.localidadParaTipo(
          tipo: traslado.tipoDestino,
          valor: traslado.destino,
          paciente: paciente,
          localidadesPorId: localidadesPorId,
          localidadesPorNombreHospital: localidadesPorNombreHospital,
        ),
        ubicacion: servicio?.destinoUbicacionCentro ?? '-',
      ),
    );
  }

  final DetalleExtremoRuta origen;
  final DetalleExtremoRuta destino;
}
