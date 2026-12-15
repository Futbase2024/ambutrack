import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Helpers puros de formato para el diálogo de detalles del traslado
abstract final class DetalleTrasladoFormat {
  /// Estados en los que el traslado ya no admite incidencias nuevas
  static const Set<String> _estadosCerrados = <String>{'finalizado', 'cancelado', 'anulado', 'no_realizado'};

  /// `true` si el traslado está cerrado (finalizado, cancelado, anulado o no realizado)
  static bool estaCerrado(String? estado) => _estadosCerrados.contains(estado);

  /// Formatea el tipo de recurrencia
  static String tipoRecurrencia(String? tipo) {
    if (tipo == null) {
      return 'ÚNICO';
    }
    switch (tipo.toLowerCase()) {
      case 'unico':
        return 'ÚNICO';
      case 'diario':
        return 'DIARIO';
      case 'semanal':
        return 'SEMANAL';
      case 'semanas_alternas':
        return 'SEMANAS ALTERNAS';
      case 'dias_alternos':
        return 'DÍAS ALTERNOS';
      case 'mensual':
        return 'MENSUAL';
      case 'especifico':
        return 'FECHAS ESPECÍFICAS';
      default:
        return tipo.toUpperCase();
    }
  }

  /// Formatea el tipo de origen/destino
  static String tipoOrigenDestino(String? tipo) {
    if (tipo == null) {
      return 'No especificado';
    }
    switch (tipo.toLowerCase()) {
      case 'domicilio_paciente':
        return 'Domicilio del Paciente';
      case 'centro_hospitalario':
        return 'Centro Hospitalario';
      case 'otro_domicilio':
        return 'Otro Domicilio';
      default:
        return tipo;
    }
  }

  /// Obtiene el color según la prioridad
  static Color colorPrioridad(int prioridad) {
    if (prioridad <= 3) {
      return AppColors.error;
    }
    if (prioridad <= 6) {
      return AppColors.warning;
    }
    return AppColors.success;
  }

  /// Obtiene el color según el estado
  static Color colorEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'pendiente':
        return AppColors.warning;
      case 'asignado':
        return AppColors.info;
      case 'enviado':
      case 'recibido por conductor':
        return AppColors.primary;
      case 'en origen':
      case 'saliendo de origen':
      case 'en tránsito':
        return AppColors.secondary;
      case 'en destino':
      case 'finalizado':
        return AppColors.success;
      case 'cancelado':
      case 'anulado':
      case 'no realizado':
        return AppColors.error;
      default:
        return AppColors.textSecondaryLight;
    }
  }

  /// Construye la dirección completa del paciente
  static String direccionCompleta(PacienteEntity? paciente) {
    if (paciente == null) {
      return 'No disponible';
    }
    final StringBuffer direccion = StringBuffer();
    if (paciente.domicilioDireccion != null && paciente.domicilioDireccion!.isNotEmpty) {
      direccion.write(paciente.domicilioDireccion);
    }
    if (paciente.domicilioPiso != null && paciente.domicilioPiso!.isNotEmpty) {
      direccion.write(', Piso ${paciente.domicilioPiso}');
    }
    if (paciente.domicilioPuerta != null && paciente.domicilioPuerta!.isNotEmpty) {
      direccion.write(', Pta ${paciente.domicilioPuerta}');
    }
    return direccion.isEmpty ? 'No disponible' : direccion.toString();
  }

  /// Construye el detalle del origen o destino
  static String origenDestinoDetalle(
    String? tipo,
    String? valor,
    String? ubicacionCentro,
    PacienteEntity? paciente,
  ) {
    if (tipo == 'centro_hospitalario' && valor != null && valor.isNotEmpty) {
      final String ubicacion =
          ubicacionCentro != null && ubicacionCentro.isNotEmpty ? ' ($ubicacionCentro)' : '';
      return '$valor$ubicacion';
    }
    if (tipo == 'domicilio_paciente' && paciente != null) {
      return direccionCompleta(paciente);
    }
    return valor ?? 'DOMICILIO';
  }

  /// Obtiene la localidad según el tipo de origen/destino
  static String localidadParaTipo({
    required String? tipo,
    required String? valor,
    required PacienteEntity? paciente,
    required Map<String, String> localidadesPorId,
    required Map<String, String> localidadesPorNombreHospital,
  }) {
    if (tipo == 'domicilio_paciente' && paciente?.localidadId != null) {
      return localidadesPorId[paciente!.localidadId!] ?? '-';
    }
    if (tipo == 'centro_hospitalario' && valor != null && valor.isNotEmpty) {
      return localidadesPorNombreHospital[valor] ?? '-';
    }
    return '-';
  }

  /// Verifica si tiene requisitos especiales
  static bool tieneRequisitos(ServicioEntity servicio) {
    return servicio.requiereSillaRuedas ||
        servicio.requiereCamilla ||
        servicio.requiereAyuda ||
        servicio.requiereAcompanante;
  }

  /// Verifica si hay observaciones
  static bool hayObservaciones(TrasladoEntity traslado, ServicioEntity? servicio) {
    return (traslado.observaciones != null && traslado.observaciones!.isNotEmpty) ||
        (traslado.observacionesMedicas != null && traslado.observacionesMedicas!.isNotEmpty) ||
        (servicio?.observaciones != null && servicio!.observaciones!.isNotEmpty) ||
        (servicio?.observacionesMedicas != null && servicio!.observacionesMedicas!.isNotEmpty);
  }
}
