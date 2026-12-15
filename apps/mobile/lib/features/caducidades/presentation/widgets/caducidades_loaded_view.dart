import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/states/states.dart';
import '../bloc/caducidades_bloc.dart';
import '../bloc/caducidades_event.dart';
import '../pages/detalle_caducidad_page.dart';
import 'caducidad_vista.dart';
import 'lista/caducidad_tarjeta.dart';
import 'lista/caducidades_resumen.dart';

/// Vista con las caducidades cargadas: tarjetas resumen (filtro) y lista
///
/// El filtro y la búsqueda se aplican en local para que los contadores
/// del resumen reflejen siempre el total del vehículo.
class CaducidadesLoadedView extends StatelessWidget {
  const CaducidadesLoadedView({
    super.key,
    required this.items,
    required this.vehiculoId,
    required this.busqueda,
    required this.filtro,
    required this.onFiltro,
  });

  final List<StockVehiculoEntity> items;
  final String vehiculoId;
  final String busqueda;
  final GrupoCaducidad? filtro;
  final ValueChanged<GrupoCaducidad?> onFiltro;

  @override
  Widget build(BuildContext context) {
    final List<StockVehiculoEntity> ordenados = List<StockVehiculoEntity>.of(items)..sort(_porFecha);
    final Map<GrupoCaducidad, int> conteos = <GrupoCaducidad, int>{
      for (final GrupoCaducidad g in GrupoCaducidad.values)
        g: ordenados.where((StockVehiculoEntity i) => CaducidadVista(i).grupo == g).length,
    };
    final String texto = _normalizar(busqueda.trim());
    final List<StockVehiculoEntity> visibles = ordenados
        .where((StockVehiculoEntity i) => filtro == null || CaducidadVista(i).grupo == filtro)
        .where((StockVehiculoEntity i) => texto.isEmpty || _coincide(i, texto))
        .toList();

    return RefreshIndicator(
      onRefresh: () async => context.read<CaducidadesBloc>().add(const CaducidadesEvent.refrescar()),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: <Widget>[
          CaducidadesResumen(conteos: conteos, filtro: filtro, onFiltro: onFiltro),
          const SizedBox(height: 16),
          if (visibles.isEmpty)
            _SinResultados(hayItems: items.isNotEmpty)
          else
            for (final StockVehiculoEntity item in visibles)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: CaducidadTarjeta(item: item, onTap: () => _abrirDetalle(context, item)),
              ),
        ],
      ),
    );
  }

  void _abrirDetalle(BuildContext context, StockVehiculoEntity item) {
    // Capturar el BLoC antes de navegar: el detalle comparte la instancia
    final CaducidadesBloc bloc = context.read<CaducidadesBloc>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<CaducidadesBloc>.value(
          value: bloc,
          child: DetalleCaducidadPage(item: item, vehiculoId: vehiculoId),
        ),
      ),
    );
  }

  /// Primero lo que caduca antes; sin fecha al final
  static int _porFecha(StockVehiculoEntity a, StockVehiculoEntity b) {
    final DateTime? fa = a.fechaCaducidad;
    final DateTime? fb = b.fechaCaducidad;
    if (fa == null || fb == null) return fa == null ? (fb == null ? 0 : 1) : -1;
    return fa.compareTo(fb);
  }

  static bool _coincide(StockVehiculoEntity item, String texto) {
    return <String?>[item.productoNombre, item.nombreComercial, item.lote]
        .any((String? campo) => campo != null && _normalizar(campo).contains(texto));
  }

  static String _normalizar(String s) {
    const String conTilde = 'áéíóúüàèìòù';
    const String sinTilde = 'aeiouuaeiou';
    final StringBuffer buffer = StringBuffer();
    for (final String c in s.toLowerCase().split('')) {
      final int i = conTilde.indexOf(c);
      buffer.write(i == -1 ? c : sinTilde[i]);
    }
    return buffer.toString();
  }
}

/// Estado vacío: sin material con caducidad, o sin resultados del filtro/búsqueda
class _SinResultados extends StatelessWidget {
  const _SinResultados({required this.hayItems});

  final bool hayItems;

  @override
  Widget build(BuildContext context) {
    // Altura acotada: AppEmptyState ocupa el alto disponible y aquí está dentro de un ListView
    return SizedBox(
      height: 360,
      child: hayItems
          ? const AppEmptyState(
              icon: Icons.search_off,
              title: 'Sin resultados',
              message: 'No hay material que coincida con el filtro o la búsqueda',
            )
          : const AppEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Sin caducidades',
              message: 'El material con fecha de caducidad de la ambulancia aparecerá aquí',
            ),
    );
  }
}
