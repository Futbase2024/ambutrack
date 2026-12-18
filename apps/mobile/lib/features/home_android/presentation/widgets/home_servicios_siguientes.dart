import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../servicios/presentation/widgets/card/servicio_ruta_info.dart';
import 'home_servicio_fila.dart';

/// "A continuación": resto de servicios en filas compactas.
/// Las paradas consecutivas de una ruta compartida se agrupan en un bloque.
class HomeServiciosSiguientes extends StatelessWidget {
  const HomeServiciosSiguientes({super.key, required this.traslados, required this.total});

  /// Servicios tras el principal, en orden
  final List<TrasladoEntity> traslados;

  /// Total de servicios (incluido el principal) para "N DE M"
  final int total;

  /// Agrupa las paradas consecutivas de ruta compartida; el resto van sueltos
  static List<List<TrasladoEntity>> _grupos(List<TrasladoEntity> lista) {
    final List<List<TrasladoEntity>> grupos = <List<TrasladoEntity>>[];
    for (final TrasladoEntity t in lista) {
      final bool sigueRuta = t.enRutaCompartida && grupos.isNotEmpty && grupos.last.first.enRutaCompartida;
      if (sigueRuta) {
        grupos.last.add(t);
      } else {
        grupos.add(<TrasladoEntity>[t]);
      }
    }
    return grupos;
  }

  @override
  Widget build(BuildContext context) {
    if (traslados.isEmpty) return const SizedBox.shrink();
    final List<Widget> hijos = <Widget>[];
    int numero = 2;
    for (final List<TrasladoEntity> grupo in _grupos(traslados)) {
      final List<Widget> filas = <Widget>[
        for (int i = 0; i < grupo.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 8),
          HomeServicioFila(
            key: ValueKey<String>(grupo[i].id),
            traslado: grupo[i],
            numero: numero + i,
            total: total,
          ),
        ],
      ];
      numero += grupo.length;
      hijos.add(const SizedBox(height: 8));
      hijos.add(grupo.first.enRutaCompartida ? _BloqueRuta(paradas: grupo, filas: filas) : filas.single);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'A CONTINUACIÓN',
          style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted, letterSpacing: 0.6),
        ),
        ...hijos,
      ],
    );
  }
}

/// Bloque de ruta compartida: cabecera con nº de paradas y la siguiente
class _BloqueRuta extends StatelessWidget {
  const _BloqueRuta({required this.paradas, required this.filas});

  final List<TrasladoEntity> paradas;
  final List<Widget> filas;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity siguiente = paradas.first;
    final int n = paradas.length;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
            child: Row(
              children: <Widget>[
                const Icon(Icons.alt_route, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'RUTA COMPARTIDA · $n ${n == 1 ? 'PARADA' : 'PARADAS'} · siguiente: '
                    'parada ${siguiente.rutaOrdenRecogida} (${ServicioRutaInfo.textoHora(siguiente)})',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(color: AppColors.primary, letterSpacing: 0.3),
                  ),
                ),
              ],
            ),
          ),
          ...filas,
        ],
      ),
    );
  }
}
