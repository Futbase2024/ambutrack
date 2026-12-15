import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/badges/app_badge_estado.dart';

/// Badge de la prenda: En uso (verde), Desgaste (ámbar), Dañada (rojo), Devuelta (gris)
AppBadgeEstilo estiloEstadoPrenda(VestuarioEntity prenda) {
  if (!prenda.activo) {
    return AppBadgeEstilo.neutro('Devuelta');
  }
  switch ((prenda.estado ?? '').toLowerCase()) {
    case 'desgastado':
    case 'regular':
      return AppBadgeEstilo.aviso('Desgaste');
    case 'roto':
    case 'malo':
    case 'baja':
      return AppBadgeEstilo.error('Dañada');
    default:
      return AppBadgeEstilo.ok('En uso');
  }
}

/// Badge del estado de una solicitud
AppBadgeEstilo estiloEstadoSolicitud(EstadoSolicitudVestuario estado) {
  switch (estado) {
    case EstadoSolicitudVestuario.pendiente:
    case EstadoSolicitudVestuario.aprobada:
      return AppBadgeEstilo.aviso(estado.label);
    case EstadoSolicitudVestuario.entregada:
      return AppBadgeEstilo.ok(estado.label);
    case EstadoSolicitudVestuario.rechazada:
      return AppBadgeEstilo.error(estado.label);
    case EstadoSolicitudVestuario.cancelada:
      return AppBadgeEstilo.neutro(estado.label);
  }
}

/// Icono según el nombre de la prenda
IconData iconoPrenda(String prenda) {
  final String p = prenda.toLowerCase();
  if (p.contains('bota') || p.contains('calzado') || p.contains('zapat')) {
    return Icons.hiking;
  }
  if (p.contains('chaleco')) {
    return Icons.shield_outlined;
  }
  if (p.contains('pantal')) {
    return Icons.straighten;
  }
  if (p.contains('guante')) {
    return Icons.back_hand_outlined;
  }
  return Icons.checkroom;
}

/// Icono del tipo de solicitud
IconData iconoTipoSolicitud(TipoSolicitudVestuario tipo) {
  switch (tipo) {
    case TipoSolicitudVestuario.nueva:
      return Icons.add_shopping_cart;
    case TipoSolicitudVestuario.reposicion:
      return Icons.autorenew;
    case TipoSolicitudVestuario.cambioTalla:
      return Icons.straighten;
    case TipoSolicitudVestuario.devolucion:
      return Icons.assignment_return_outlined;
  }
}

/// "Chaqueta" a partir de "CHAQUETA" (los nombres se guardan en mayúsculas)
String capitalizar(String texto) {
  final String t = texto.trim();
  return t.isEmpty ? '-' : '${t[0].toUpperCase()}${t.substring(1).toLowerCase()}';
}
