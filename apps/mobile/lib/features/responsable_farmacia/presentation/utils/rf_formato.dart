import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/badges/app_badge_estado.dart';
import 'rf_linea_stock.dart';

final DateFormat rfFechaCorta = DateFormat('dd/MM/yyyy');
final DateFormat rfMesAnio = DateFormat('MM/yyyy');
final DateFormat _hora = DateFormat('HH:mm');
final DateFormat _diaMes = DateFormat('dd/MM');

/// Días que se consideran "caduca pronto"
const int rfDiasCaducaPronto = 30;

/// "AMB-01 · 1234-ABC" (o solo la matrícula si no hay indicativo)
String rfEtiquetaVehiculo({String? indicativo, String? matricula}) {
  final String m = (matricula ?? '').toUpperCase();
  final String i = (indicativo ?? '').trim();
  if (i.isEmpty) {
    return m.isEmpty ? 'Vehículo' : m;
  }
  return m.isEmpty ? i : '$i · $m';
}

/// "Hoy, 09:20" · "Ayer, 18:10" · "12/12, 10:00"
String rfCuando(DateTime instante, {DateTime? ahora}) {
  final DateTime local = instante.toLocal();
  final DateTime ref = ahora ?? DateTime.now();
  final DateTime hoy = DateTime(ref.year, ref.month, ref.day);
  final int dias = hoy.difference(DateTime(local.year, local.month, local.day)).inDays;
  final String hora = _hora.format(local);
  return switch (dias) {
    0 => 'Hoy, $hora',
    1 => 'Ayer, $hora',
    _ => '${_diaMes.format(local)}, $hora',
  };
}

/// "1 ud" · "6 uds"
String rfUds(int n) => n == 1 ? '1 ud' : '$n uds';

/// Badge de un lote del almacén: Caducado › Caduca pronto › Stock bajo › OK
AppBadgeEstilo rfEstiloLinea(RfLineaStock l) {
  final int? dias = l.diasCaducidad;
  if (dias != null && dias < 0) {
    return AppBadgeEstilo.error('Caducado');
  }
  if (dias != null && dias <= rfDiasCaducaPronto) {
    return AppBadgeEstilo.aviso('Caduca pronto');
  }
  return l.stockBajo ? AppBadgeEstilo.aviso('Stock bajo') : AppBadgeEstilo.ok('OK');
}

/// Badge de una línea de dotación del vehículo
AppBadgeEstilo rfEstiloDotacion(StockVehiculoEntity l) {
  if (rfDotacionFalta(l)) {
    return AppBadgeEstilo.error('Falta');
  }
  return switch (l.estadoDotacion) {
    'caducado' => AppBadgeEstilo.error('Caducado'),
    'proximo' => AppBadgeEstilo.aviso('Caduca pronto'),
    _ => l.estadoStock == 'bajo' ? AppBadgeEstilo.aviso('Stock bajo') : AppBadgeEstilo.ok('OK'),
  };
}

/// Falta material en la línea (sin unidades o marcada como falta)
bool rfDotacionFalta(StockVehiculoEntity l) => l.estadoDotacion == 'falta' || l.estadoStock == 'sin_stock';

/// Línea de dotación sanitaria con seguimiento: sin documentos, excluidos, "no lleva" ni botellas de gas
bool rfEsEquipoSanitario(StockVehiculoEntity l) =>
    !l.esDocumento &&
    !l.excluido &&
    l.estadoDotacion != 'excluido' &&
    l.estadoDotacion != 'no_lleva' &&
    l.categoriaCodigo != 'GASES_MEDICINALES';

/// La línea necesita atención (falta, caducada, caduca pronto o stock bajo)
bool rfDotacionConAviso(StockVehiculoEntity l) =>
    rfDotacionFalta(l) ||
    const <String>{'caducado', 'proximo'}.contains(l.estadoDotacion) ||
    l.estadoStock == 'bajo';

/// Nombre corto de una botella: "Botella oxígeno 3 L" (n.º 2 si el vehículo lleva varias del mismo tipo)
String rfNombreBotella(BotellaOxigenoEntity b, {bool conPosicion = false}) {
  final String nombre = b.productoNombre.trim();
  final String base = nombre.isEmpty ? 'Botella' : '${nombre[0].toUpperCase()}${nombre.substring(1).toLowerCase()}';
  return conPosicion ? '$base · n.º ${b.posicion}' : base;
}

/// "20 %" o "Sin lectura"
String rfNivelBotella(BotellaOxigenoEntity b) => b.nivelPct == null ? 'Sin lectura' : '${b.nivelPct} %';
