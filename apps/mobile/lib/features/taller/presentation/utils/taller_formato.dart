import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/rol_label.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

/// Ruta del detalle de una orden (a pantalla completa, desde cualquier modo)
String rutaOrdenTaller(String id) => '/taller/ordenes/$id';

/// Ruta de la lista de órdenes a pantalla completa (modo Jefe de Mantenimiento)
const String rutaOrdenesTaller = '/taller/ordenes';

/// Ruta de la lista con un segmento elegido (`?segmento=`) y, si [soloMias], filtrada (`&mias=1`)
String rutaListaOrdenesTaller({SegmentoOrdenes segmento = SegmentoOrdenes.activas, bool soloMias = false}) => Uri(
  path: rutaOrdenesTaller,
  queryParameters: <String, String>{'segmento': segmento.name, if (soloMias) 'mias': '1'},
).toString();

/// Segmentos de la lista de órdenes
enum SegmentoOrdenes {
  activas('En curso', <EstadoOrdenReparacion>{EstadoOrdenReparacion.abierta, EstadoOrdenReparacion.enProceso}),
  repuestos('Repuestos', <EstadoOrdenReparacion>{EstadoOrdenReparacion.esperandoRepuestos}),
  finalizadas('Finalizadas', <EstadoOrdenReparacion>{EstadoOrdenReparacion.finalizada}),
  cerradas('Cerradas', <EstadoOrdenReparacion>{EstadoOrdenReparacion.cerrada, EstadoOrdenReparacion.anulada});

  const SegmentoOrdenes(this.etiqueta, this.estados);

  final String etiqueta;
  final Set<EstadoOrdenReparacion> estados;
}

/// Badge del estado de una orden
AppBadgeEstilo estiloEstadoOrden(EstadoOrdenReparacion e) {
  return switch (e) {
    EstadoOrdenReparacion.abierta => AppBadgeEstilo.info(e.displayName),
    EstadoOrdenReparacion.enProceso => AppBadgeEstilo.aviso(e.displayName),
    EstadoOrdenReparacion.esperandoRepuestos => AppBadgeEstilo.aviso('Esperando repuestos'),
    EstadoOrdenReparacion.finalizada => AppBadgeEstilo.ok(e.displayName),
    EstadoOrdenReparacion.cerrada => AppBadgeEstilo.neutro(e.displayName),
    EstadoOrdenReparacion.anulada => AppBadgeEstilo.error(e.displayName),
  };
}

/// Badge de la prioridad de una orden
AppBadgeEstilo estiloPrioridadOrden(PrioridadOrdenReparacion p) {
  return switch (p) {
    PrioridadOrdenReparacion.urgente => AppBadgeEstilo.error('Urgente'),
    PrioridadOrdenReparacion.alta => AppBadgeEstilo.aviso('Alta'),
    PrioridadOrdenReparacion.normal => AppBadgeEstilo.info('Normal'),
    PrioridadOrdenReparacion.baja => AppBadgeEstilo.neutro('Baja'),
  };
}

/// Icono de la acción que lleva a [e]
IconData iconoEstadoOrden(EstadoOrdenReparacion e) {
  return switch (e) {
    EstadoOrdenReparacion.abierta => Icons.restart_alt_rounded,
    EstadoOrdenReparacion.enProceso => Icons.play_arrow_rounded,
    EstadoOrdenReparacion.esperandoRepuestos => Icons.inventory_2_outlined,
    EstadoOrdenReparacion.finalizada => Icons.task_alt_rounded,
    EstadoOrdenReparacion.cerrada => Icons.lock_outline_rounded,
    EstadoOrdenReparacion.anulada => Icons.block_rounded,
  };
}

/// Texto del botón que lleva a [destino] desde [origen]
String accionEstadoOrden(EstadoOrdenReparacion origen, EstadoOrdenReparacion destino) {
  return switch (destino) {
    EstadoOrdenReparacion.enProceso => origen == EstadoOrdenReparacion.abierta ? 'Empezar trabajo' : 'Reanudar trabajo',
    EstadoOrdenReparacion.esperandoRepuestos => 'Esperando repuestos',
    EstadoOrdenReparacion.finalizada => 'Finalizar orden',
    EstadoOrdenReparacion.cerrada => 'Cerrar orden',
    EstadoOrdenReparacion.anulada => 'Anular orden',
    EstadoOrdenReparacion.abierta => 'Reactivar orden',
  };
}

/// Prioridad de la orden equivalente a la de la avería
PrioridadOrdenReparacion prioridadOrdenDeAveria(PrioridadIncidencia p) {
  return switch (p) {
    PrioridadIncidencia.baja => PrioridadOrdenReparacion.baja,
    PrioridadIncidencia.media => PrioridadOrdenReparacion.normal,
    PrioridadIncidencia.alta => PrioridadOrdenReparacion.alta,
    PrioridadIncidencia.critica => PrioridadOrdenReparacion.urgente,
  };
}

/// Roles del usuario autenticado
List<String> rolesTaller(BuildContext context) {
  final AuthState auth = context.read<AuthBloc>().state;
  return auth is AuthAuthenticated ? auth.user.roles : const <String>[];
}

/// ID del usuario autenticado
String? usuarioTallerId(BuildContext context) {
  final AuthState auth = context.read<AuthBloc>().state;
  return auth is AuthAuthenticated ? auth.user.id : null;
}

/// Admin o jefe de mantenimiento: cierra, anula, reabre y confirma averías
bool esJefeTaller(Iterable<String> roles) => tieneAlgunRol(roles, const <String>{'admin', 'jefe_mantenimiento'});

/// Mensaje legible de un error del repositorio (quita el "Exception: ")
String mensajeErrorTaller(Object e, String porDefecto) {
  final String texto = e.toString().replaceFirst(RegExp(r'^(Exception: )+'), '').trim();
  return texto.isEmpty || texto.length > 200 ? porDefecto : texto;
}

/// Importe en euros con coma decimal: "125,50 €"
String importeTaller(double v) => '${v.toStringAsFixed(2).replaceAll('.', ',')} €';

/// Ficha de una avería: la del jefe de mantenimiento si tiene ese modo; si no, la del mecánico
String rutaAveriaTaller(String id, Iterable<String> roles) =>
    esJefeTaller(roles) ? '/jefe-mantenimiento/incidencias/$id' : '/mecanico/averias/$id';
