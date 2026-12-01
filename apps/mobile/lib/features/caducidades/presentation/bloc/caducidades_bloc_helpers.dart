part of 'caducidades_bloc.dart';

/// Datos relevantes del estado `loaded` (evita repetir `maybeWhen` de 10 parámetros)
class _DatosCargados {
  const _DatosCargados({
    required this.items,
    required this.vehiculoId,
    required this.filtroActual,
  });

  final List<StockVehiculoEntity> items;
  final String vehiculoId;
  final String? filtroActual;

  /// Busca un item por id en la lista cargada
  StockVehiculoEntity? buscarItem(String itemId) {
    for (final StockVehiculoEntity item in items) {
      if (item.id == itemId) {
        return item;
      }
    }
    debugPrint('⚠️ Item $itemId no encontrado en la lista');
    return null;
  }
}

/// Extrae los datos del estado si está en `loaded`; si no, devuelve null
_DatosCargados? _datosCargados(CaducidadesState state) {
  return state.maybeWhen(
    loaded: (items, alertas, vehiculoId, filtroActual, total, ok, proximos, criticos, caducados, isRefreshing) =>
        _DatosCargados(items: items, vehiculoId: vehiculoId, filtroActual: filtroActual),
    orElse: () => null,
  );
}

/// Cambios editables de un item de stock (evento `actualizarItem`)
class _CambiosItem {
  const _CambiosItem({
    required this.itemId,
    required this.cantidadActual,
    this.fechaCaducidad,
    this.lote,
    this.ubicacion,
    this.observaciones,
  });

  final String itemId;
  final int cantidadActual;
  final DateTime? fechaCaducidad;
  final String? lote;
  final String? ubicacion;
  final String? observaciones;

  /// Construye el item actualizado conservando los datos no editables
  StockVehiculoEntity aplicarA(StockVehiculoEntity actual) {
    return StockVehiculoEntity(
      id: actual.id,
      vehiculoId: actual.vehiculoId,
      productoId: actual.productoId,
      cantidadActual: cantidadActual,
      cantidadMinima: actual.cantidadMinima,
      fechaCaducidad: fechaCaducidad,
      lote: lote,
      ubicacion: ubicacion,
      observaciones: observaciones,
      updatedAt: DateTime.now(),
      updatedBy: null,
      matricula: actual.matricula,
      tipoVehiculo: actual.tipoVehiculo,
      productoNombre: actual.productoNombre,
      nombreComercial: actual.nombreComercial,
      categoriaCodigo: actual.categoriaCodigo,
      categoriaNombre: actual.categoriaNombre,
      estadoStock: actual.estadoStock,
      estadoCaducidad: actual.estadoCaducidad,
    );
  }
}

/// Recuento de items por estado de caducidad
class _EstadisticasCaducidad {
  const _EstadisticasCaducidad({
    required this.total,
    required this.ok,
    required this.proximos,
    required this.criticos,
    required this.caducados,
  });

  factory _EstadisticasCaducidad.desde(List<StockVehiculoEntity> items) {
    int contar(String estado) => items.where((StockVehiculoEntity i) => i.estadoCaducidad == estado).length;
    return _EstadisticasCaducidad(
      total: items.length,
      ok: contar('ok'),
      proximos: contar('proximo'),
      criticos: contar('critico'),
      caducados: contar('caducado'),
    );
  }

  final int total;
  final int ok;
  final int proximos;
  final int criticos;
  final int caducados;
}

/// Traza de depuración de los datos cargados
void _logDatosCargados(
  List<StockVehiculoEntity> items,
  _EstadisticasCaducidad stats,
  int alertasActivas,
) {
  debugPrint('✅ CaducidadesBloc: Datos cargados');
  debugPrint('   - Total items: ${stats.total}');
  debugPrint('   - OK: ${stats.ok}');
  debugPrint('   - Próximos: ${stats.proximos}');
  debugPrint('   - Críticos: ${stats.criticos}');
  debugPrint('   - Caducados: ${stats.caducados}');
  debugPrint('   - Alertas activas: $alertasActivas');

  if (items.isNotEmpty) {
    debugPrint('📊 Estados de items:');
    for (final StockVehiculoEntity item in items) {
      debugPrint('   - ${item.productoNombre}: estado="${item.estadoCaducidad}", fecha=${item.fechaCaducidad}');
    }
  }
}
