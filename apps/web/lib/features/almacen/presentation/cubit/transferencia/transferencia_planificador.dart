import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';

/// Reglas puras de la transferencia almacén → vehículo (FEFO, reparto entre lotes, orden de destinos).
///
/// Replican el criterio de `fn_lote_fefo` en Supabase: lote activo, no caducado, con unidades
/// disponibles (actual − reservada), ordenado por caducidad (sin fecha al final).
class TransferenciaPlanificador {
  const TransferenciaPlanificador._();

  /// Lotes válidos de un producto en orden FEFO. Si [almacenId] es null, de cualquier almacén.
  static List<StockEntity> lotesFefo(List<StockEntity> stocks, String productoId, {String? almacenId}) {
    final DateTime hoy = DateTime.now();
    final DateTime hoySinHora = DateTime(hoy.year, hoy.month, hoy.day);
    final List<StockEntity> lotes = stocks.where((StockEntity s) {
      final DateTime? cad = s.fechaCaducidad;
      return s.idProducto == productoId &&
          (almacenId == null || s.idAlmacen == almacenId) &&
          s.activo &&
          s.cantidadDisponible >= 1 &&
          (cad == null || !cad.isBefore(hoySinHora));
    }).toList()
      ..sort(_porCaducidad);
    return lotes;
  }

  static int _porCaducidad(StockEntity a, StockEntity b) {
    final DateTime? fa = a.fechaCaducidad;
    final DateTime? fb = b.fechaCaducidad;
    if (fa == null && fb == null) {
      return 0;
    }
    if (fa == null) {
      return 1;
    }
    if (fb == null) {
      return -1;
    }
    return fa.compareTo(fb);
  }

  /// true si [lote] es el primero en caducar (o caduca el mismo día que el primero)
  static bool esFefo(StockEntity lote, List<StockEntity> lotesOrdenados) {
    if (lotesOrdenados.isEmpty) {
      return true;
    }
    final StockEntity primero = lotesOrdenados.first;
    if (primero.id == lote.id) {
      return true;
    }
    final DateTime? fp = primero.fechaCaducidad;
    final DateTime? fl = lote.fechaCaducidad;
    return fp != null && fl != null && !fl.isAfter(fp);
  }

  /// Reparte [cantidad] entre los lotes en orden FEFO, agotando cada uno antes de pasar al siguiente
  static List<TransferenciaItem> repartirFefo({
    required int cantidad,
    required List<StockEntity> lotes,
    required String productoNombre,
    String? unidad,
  }) {
    final List<TransferenciaItem> items = <TransferenciaItem>[];
    int pendiente = cantidad;
    for (final StockEntity lote in lotes) {
      if (pendiente <= 0) {
        break;
      }
      final int toma = pendiente.clamp(0, lote.cantidadDisponible.floor());
      if (toma > 0) {
        items.add(TransferenciaItem(lote: lote, cantidad: toma, productoNombre: productoNombre, unidad: unidad));
        pendiente -= toma;
      }
    }
    return items;
  }

  /// Destinos de un producto: primero los que más unidades necesitan, luego los que lo llevan
  static List<DestinoVehiculo> destinos(List<VehiculoEntity> vehiculos, List<StockVehiculoEntity> lineas) {
    final Map<String, StockVehiculoEntity> porVehiculo = <String, StockVehiculoEntity>{
      for (final StockVehiculoEntity l in lineas)
        if (!l.excluido) l.vehiculoId: l,
    };
    final List<DestinoVehiculo> destinos = vehiculos
        .map((VehiculoEntity v) => DestinoVehiculo(vehiculo: v, linea: porVehiculo[v.id]))
        .toList()
      ..sort((DestinoVehiculo a, DestinoVehiculo b) {
        final int porFaltan = b.faltan.compareTo(a.faltan);
        if (porFaltan != 0) {
          return porFaltan;
        }
        if (a.llevaProducto != b.llevaProducto) {
          return a.llevaProducto ? -1 : 1;
        }
        return a.vehiculo.matricula.compareTo(b.vehiculo.matricula);
      });
    return destinos;
  }

  /// Líneas del vehículo que necesitan reposición (faltan unidades), con la propuesta FEFO
  static List<LineaReposicion> lineasAReponer(List<StockVehiculoEntity> dotacion, List<StockEntity> stocks) {
    final List<LineaReposicion> lineas = <LineaReposicion>[];
    for (final StockVehiculoEntity l in dotacion) {
      final int faltan = (l.cantidadMinima ?? 0) - l.cantidadActual;
      if (l.excluido || l.tipoItem == 'documento' || faltan <= 0) {
        continue;
      }
      final List<StockEntity> lotes = lotesFefo(stocks, l.productoId);
      final int disponible = lotes.fold<int>(0, (int acc, StockEntity s) => acc + s.cantidadDisponible.floor());
      final int propuesta = faltan.clamp(0, disponible);
      lineas.add(LineaReposicion(linea: l, lotesFefo: lotes, cantidad: propuesta, incluida: propuesta > 0));
    }
    return lineas;
  }
}
