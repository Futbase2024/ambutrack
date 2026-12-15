import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/states/states.dart';
import '../cubit/vestuario_state.dart';
import 'prenda_tarjeta.dart';

/// Prendas del trabajador en cuadrícula de 2 columnas + historial plegable
///
/// Si el número de prendas es impar, la última ocupa el ancho completo.
class PrendasCuadricula extends StatelessWidget {
  const PrendasCuadricula({required this.state, required this.onPrenda, required this.onRefrescar, super.key});

  final VestuarioState state;
  final ValueChanged<VestuarioEntity> onPrenda;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    final List<VestuarioEntity> activas = state.prendasActivas;
    final List<VestuarioEntity> historial = state.prendasHistorial;
    if (activas.isEmpty && historial.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefrescar,
        child: const AppEmptyState(
          icon: Icons.checkroom_outlined,
          title: 'Sin prendas asignadas',
          message: 'Cuando almacén te entregue vestuario aparecerá aquí. Puedes pedirlo con el botón de abajo.',
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          _Cuadricula(prendas: activas, state: state, onPrenda: onPrenda),
          if (historial.isNotEmpty) _Historial(prendas: historial),
        ],
      ),
    );
  }
}

class _Cuadricula extends StatelessWidget {
  const _Cuadricula({required this.prendas, required this.state, required this.onPrenda});

  final List<VestuarioEntity> prendas;
  final VestuarioState state;
  final ValueChanged<VestuarioEntity> onPrenda;

  @override
  Widget build(BuildContext context) {
    final List<Widget> filas = <Widget>[];
    for (int i = 0; i < prendas.length; i += 2) {
      final bool sola = i + 1 >= prendas.length;
      filas.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: sola
              ? _Celda(prenda: prendas[i], state: state, onPrenda: onPrenda, ancha: true)
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(child: _Celda(prenda: prendas[i], state: state, onPrenda: onPrenda)),
                      const SizedBox(width: 12),
                      Expanded(child: _Celda(prenda: prendas[i + 1], state: state, onPrenda: onPrenda)),
                    ],
                  ),
                ),
        ),
      );
    }
    return Column(children: filas);
  }

}

class _Celda extends StatelessWidget {
  const _Celda({required this.prenda, required this.state, required this.onPrenda, this.ancha = false});

  final VestuarioEntity prenda;
  final VestuarioState state;
  final ValueChanged<VestuarioEntity> onPrenda;
  final bool ancha;

  @override
  Widget build(BuildContext context) => PrendaTarjeta(
        prenda: prenda,
        ancha: ancha,
        enCurso: state.tieneSolicitudAbierta(prenda.id),
        onTap: () => onPrenda(prenda),
      );
}

/// Prendas devueltas o dadas de baja, plegadas por defecto
class _Historial extends StatelessWidget {
  const _Historial({required this.prendas});

  final List<VestuarioEntity> prendas;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        iconColor: AppColors.onSurfaceMuted,
        collapsedIconColor: AppColors.onSurfaceMuted,
        title: Text(
          'Devueltas (${prendas.length})',
          style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurfaceMuted),
        ),
        children: <Widget>[
          for (final VestuarioEntity p in prendas)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: PrendaTarjeta(prenda: p, ancha: true)),
        ],
      ),
    );
  }
}
