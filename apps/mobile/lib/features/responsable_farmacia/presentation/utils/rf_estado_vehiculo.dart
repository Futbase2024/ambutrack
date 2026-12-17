import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import '../../../../core/widgets/badges/app_badge_estado.dart';
import 'rf_formato.dart';

/// Gravedad del estado sanitario de un vehículo (ordena la flota: primero lo urgente)
enum RfGravedad { falta, aviso, ok }

/// Estado sanitario de un vehículo: dotación, botellas de oxígeno e ITS
class RfEstadoVehiculo {
  const RfEstadoVehiculo({
    required this.vehiculo,
    this.resumen,
    this.dotacion,
    this.botellas = const <BotellaOxigenoEntity>[],
    this.its,
  });

  final VehiculoEntity vehiculo;

  /// Resumen de la dotación (lista de flota) o la dotación completa (ficha del vehículo)
  final VehiculoStockResumenEntity? resumen;
  final List<StockVehiculoEntity>? dotacion;
  final List<BotellaOxigenoEntity> botellas;
  final ItsEstadoVehiculoEntity? its;

  /// "AMB-01" (alias o número interno; si no hay, la matrícula)
  String get indicativo {
    final String? i = (vehiculo.alias?.trim().isNotEmpty ?? false) ? vehiculo.alias : vehiculo.numeroInterno;
    return (i == null || i.trim().isEmpty) ? vehiculo.matricula.toUpperCase() : i.trim();
  }

  bool get tieneIndicativo => indicativo != vehiculo.matricula.toUpperCase();

  /// "SVA · A1" / tipo de vehículo
  String get descripcion => <String?>[vehiculo.tipoVehiculo, vehiculo.clasificacion]
      .whereType<String>()
      .where((String s) => s.trim().isNotEmpty)
      .join(' · ');

  bool get conFaltas {
    final VehiculoStockResumenEntity? r = resumen;
    if (r != null) {
      return r.itemsSinStock > 0 || r.itemsCaducados > 0 || r.itemsStockBajo > 0;
    }
    return _equipo.any(
      (StockVehiculoEntity l) => rfDotacionFalta(l) || l.estadoDotacion == 'caducado' || l.estadoStock == 'bajo',
    );
  }

  bool get caducaPronto {
    final VehiculoStockResumenEntity? r = resumen;
    if (r != null) {
      return r.itemsProximosCaducar > 0;
    }
    return _equipo.any((StockVehiculoEntity l) => l.estadoDotacion == 'proximo');
  }

  /// Dotación sanitaria con seguimiento (sin documentos, excluidos ni botellas de gas)
  Iterable<StockVehiculoEntity> get _equipo => (dotacion ?? const <StockVehiculoEntity>[]).where(rfEsEquipoSanitario);

  bool get oxigenoBajo => botellas.any((BotellaOxigenoEntity b) => b.bajo);

  /// ITS vencida, a punto de vencer, desfavorable o sin registrar
  bool get itsProxima => its != null && its!.estado != ItsEstado.vigente;

  bool get _itsGrave {
    final ItsEstado? e = its?.estado;
    return e == ItsEstado.caducada || e == ItsEstado.desfavorable;
  }

  RfGravedad get gravedad {
    if (conFaltas || oxigenoBajo || _itsGrave) {
      return RfGravedad.falta;
    }
    if (caducaPronto || itsProxima) {
      return RfGravedad.aviso;
    }
    return RfGravedad.ok;
  }

  AppBadgeEstilo get badge => switch (gravedad) {
    RfGravedad.falta => AppBadgeEstilo.error('Falta'),
    RfGravedad.aviso => AppBadgeEstilo.aviso(caducaPronto ? 'Caduca pronto' : 'ITS próxima'),
    RfGravedad.ok => AppBadgeEstilo.ok('OK'),
  };

  /// "1 / 2 uds · 20 %": botellas por encima del umbral / total, y el nivel más bajo
  String get textoOxigeno {
    if (botellas.isEmpty) {
      return 'Sin botellas';
    }
    final int llenas = botellas.where((BotellaOxigenoEntity b) => !b.bajo).length;
    final List<int> niveles = botellas.map((BotellaOxigenoEntity b) => b.nivelPct).whereType<int>().toList();
    final String base = '$llenas / ${rfUds(botellas.length)}';
    if (niveles.isEmpty) {
      return '$base · sin lectura';
    }
    return '$base · ${niveles.reduce((int a, int b) => a < b ? a : b)} %';
  }

  static String _dias(int n) => n == 1 ? '1 día' : '$n días';

  /// "Vigente 05/2027" / "Vence en 8 días" / "Caducada" / "Sin ITS"
  String get textoIts {
    final ItsEstadoVehiculoEntity? e = its;
    if (e == null) {
      return '—';
    }
    final DateTime? vence = e.fechaVencimiento;
    final int? dias = e.diasRestantes;
    return switch (e.estado) {
      ItsEstado.vigente => vence == null ? 'Vigente' : 'Vigente ${rfMesAnio.format(vence)}',
      ItsEstado.proxima || ItsEstado.critica => dias == null ? 'Próxima' : 'Vence en ${_dias(dias)}',
      ItsEstado.caducada => 'Caducada',
      ItsEstado.desfavorable => 'Desfavorable',
      ItsEstado.sinIts => 'Sin ITS',
    };
  }
}
