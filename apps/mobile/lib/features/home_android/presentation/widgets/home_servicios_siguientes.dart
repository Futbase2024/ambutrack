import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../servicios/presentation/widgets/card/servicio_ruta_info.dart';
import '../../domain/siguiente_accion.dart';
import 'home_servicio_compacto.dart';

/// "A continuación": resto de servicios en tarjetas compactas con deslizador.
/// Las paradas consecutivas de una ruta compartida se agrupan en un bloque.
class HomeServiciosSiguientes extends StatelessWidget {
  const HomeServiciosSiguientes({super.key, required this.traslados, required this.sugerencia});

  /// Servicios tras el sugerido, en orden
  final List<TrasladoEntity> traslados;

  /// Siguiente acción sugerida (para avisar si se salta el orden de la ruta)
  final SugerenciaAccion? sugerencia;

  /// Confirmación al avanzar [t] fuera del orden de la ruta compartida
  String? Function(EstadoTraslado) _avisoPara(TrasladoEntity t) {
    return (EstadoTraslado siguiente) {
      final SugerenciaAccion? s = sugerencia;
      if (s == null || !SiguienteAccion.saltaRuta(t, siguiente, s)) return null;
      final String otro = (s.traslado.pacienteNombre ?? 'otro paciente').toUpperCase();
      final String este = (t.pacienteNombre ?? 'este servicio').toUpperCase();
      return 'La siguiente parada de la ruta es la de $otro (${s.motivo.toLowerCase()}).\n\n'
          '¿Seguro que quieres continuar con $este?';
    };
  }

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
    for (final List<TrasladoEntity> grupo in _grupos(traslados)) {
      final List<Widget> filas = <Widget>[
        for (int i = 0; i < grupo.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 8),
          HomeServicioCompacto(
            key: ValueKey<String>(grupo[i].id),
            traslado: grupo[i],
            avisoAntes: _avisoPara(grupo[i]),
          ),
        ],
      ];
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
