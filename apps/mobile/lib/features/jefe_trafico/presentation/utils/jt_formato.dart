import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';

/// Agrupación de los estados de un traslado para el resumen y los filtros
enum GrupoTraslado {
  pendientes('Pendientes', AppColors.warning, <String>{'pendiente', 'asignado', 'enviado', 'recibido_conductor'}),
  enCurso('En curso', AppColors.primary, <String>{'en_origen', 'saliendo_origen', 'en_transito', 'en_destino'}),
  finalizados('Finalizados', AppColors.success, <String>{'finalizado'}),
  cancelados('Cancelados', AppColors.error, <String>{'cancelado', 'anulado', 'no_realizado', 'suspendido'});

  const GrupoTraslado(this.etiqueta, this.color, this.estados);

  final String etiqueta;
  final Color color;
  final Set<String> estados;

  bool contiene(TrasladoEntity t) => estados.contains(t.estado ?? 'pendiente');

  static GrupoTraslado de(TrasladoEntity t) =>
      GrupoTraslado.values.firstWhere((GrupoTraslado g) => g.contiene(t), orElse: () => GrupoTraslado.pendientes);
}

/// Badge del estado de un traslado
AppBadgeEstilo estiloEstadoTraslado(TrasladoEntity t) {
  final String texto = EstadoTraslado.fromValue(t.estado)?.label ?? 'Pendiente';
  return switch (GrupoTraslado.de(t)) {
    GrupoTraslado.pendientes when t.estado == null || t.estado == 'pendiente' => AppBadgeEstilo.aviso(texto),
    GrupoTraslado.pendientes => AppBadgeEstilo.neutro(texto),
    GrupoTraslado.enCurso => AppBadgeEstilo.ok(texto),
    GrupoTraslado.finalizados => AppBadgeEstilo.ok(texto),
    GrupoTraslado.cancelados => AppBadgeEstilo.error(texto),
  };
}

/// Badge del estado de una incidencia de servicio
AppBadgeEstilo estiloIncidenciaServicio(IncidenciaTrasladoEntity i) {
  return switch (i.estado) {
    EstadoIncidenciaTraslado.abierta => AppBadgeEstilo.error(i.estado.label),
    EstadoIncidenciaTraslado.atendida => AppBadgeEstilo.aviso(i.estado.label),
    EstadoIncidenciaTraslado.resuelta => AppBadgeEstilo.ok(i.estado.label),
  };
}

/// Nombre del paciente en MAYÚSCULAS (o aviso si no hay datos)
String pacienteTraslado(TrasladoEntity t) => t.pacienteNombre?.toUpperCase() ?? 'PACIENTE SIN DATOS';

/// Origen o destino legible ("Domicilio del paciente" si no hay dirección)
String lugarTraslado(String? texto, String? tipo) {
  if (texto != null && texto.trim().isNotEmpty) {
    return texto.trim();
  }
  return tipo == 'domicilio_paciente' ? 'Domicilio del paciente' : 'Sin indicar';
}

/// "Camilla · 1 acompañante"
String movilidadTraslado(TrasladoEntity t) {
  final String modo = ModoTrasladoTextos.etiqueta(
    t.modoTraslado,
    camilla: t.requiereCamilla ?? false,
    silla: t.requiereSillaRuedas ?? false,
  );
  return '$modo · ${ModoTrasladoTextos.acompanantes(t.numAcompanantes)}';
}

/// "Ida" / "Vuelta"
String tipoTrasladoTexto(TrasladoEntity t) => t.tipoTrasladoFormateado;

/// Texto de vehículo del traslado ("Sin vehículo" si no tiene)
String vehiculoTraslado(TrasladoEntity t, Map<String, String> etiquetas) {
  final String? id = t.idVehiculo;
  if (id != null && etiquetas.containsKey(id)) {
    return etiquetas[id]!;
  }
  final String? m = t.matriculaVehiculo;
  return (m == null || m.isEmpty) ? 'Sin vehículo' : m.toUpperCase();
}

/// Texto del conductor ("Sin conductor" si no tiene)
String conductorTraslado(TrasladoEntity t, Map<String, String> nombres) {
  final String? id = t.idPersonalConductor;
  if (id == null) {
    return 'Sin conductor';
  }
  return nombres[id] ?? 'Conductor asignado';
}

/// Nombres de personal por ID, en MAYÚSCULAS
Map<String, String> nombresPersonal(List<TPersonalEntity> personal) => <String, String>{
  for (final TPersonalEntity p in personal) p.id: p.nombreCompleto.toUpperCase(),
};

/// Mensaje de error para el usuario: las reglas de negocio de la BD ya vienen redactadas
String mensajeErrorTrafico(Object error, {required String accion}) {
  if (error is PostgrestException && <String>{'22023', 'P0001', 'P0002'}.contains(error.code)) {
    return error.message;
  }
  return ErrorMapper.mensaje(error, accion: accion);
}
