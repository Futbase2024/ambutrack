import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/jm_vencimientos_cubit.dart';
import 'jm_tiles.dart';

/// Tres cifras de cabecera: vencidos, próximos 7 días y próximos 30 días
class JmVencimientosResumen extends StatelessWidget {
  const JmVencimientosResumen({super.key, required this.state});

  final JmVencimientosState state;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _Cifra(
              valor: state.contarTramo(TramoVencimiento.vencidos),
              etiqueta: 'Vencidos',
              color: AppColors.error,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Cifra(
              valor: state.contarTramo(TramoVencimiento.semana),
              etiqueta: 'En 7 días',
              color: AppColors.warning,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Cifra(
              valor: state.contarTramo(TramoVencimiento.mes) + state.contarTramo(TramoVencimiento.posteriores),
              etiqueta: 'Más adelante',
              color: AppColors.info,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cifra extends StatelessWidget {
  const _Cifra({required this.valor, required this.etiqueta, required this.color});

  final int valor;
  final String etiqueta;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final Color c = valor > 0 ? color : AppColors.inactive;
    return AppTarjeta(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('$valor', style: AppTextStyles.headline.copyWith(color: c)),
          const SizedBox(height: 2),
          Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  etiqueta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de un tramo de urgencia con sus vencimientos
class JmTramoVencimientos extends StatelessWidget {
  const JmTramoVencimientos({super.key, required this.tramo, required this.alertas, required this.onAbrir});

  final TramoVencimiento tramo;
  final List<AlertaMantenimientoEntity> alertas;
  final ValueChanged<AlertaMantenimientoEntity> onAbrir;

  Color get _color => switch (tramo) {
    TramoVencimiento.vencidos => AppColors.error,
    TramoVencimiento.semana => AppColors.warning,
    TramoVencimiento.mes || TramoVencimiento.posteriores => AppColors.info,
  };

  IconData get _icono => switch (tramo) {
    TramoVencimiento.vencidos => Icons.error_outline_rounded,
    TramoVencimiento.semana => Icons.schedule_rounded,
    TramoVencimiento.mes || TramoVencimiento.posteriores => Icons.event_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: tramo.titulo,
      icono: _icono,
      color: _color,
      contador: alertas.length,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < alertas.length; i++) ...<Widget>[
            if (i > 0) const JefaturaDivisor(),
            JmVencimientoTile(alerta: alertas[i], onTap: () => onAbrir(alertas[i])),
          ],
        ],
      ),
    );
  }
}

/// Chips de tipo (Todos, ITV, Seguro...) con contador
class JmFiltroTipos extends StatelessWidget {
  const JmFiltroTipos({super.key, required this.state, required this.onElegir});

  final JmVencimientosState state;
  final ValueChanged<TipoAlertaMantenimiento?> onElegir;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: <Widget>[
          for (final TipoAlertaMantenimiento? t in <TipoAlertaMantenimiento?>[null, ...state.tipos])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${t?.displayName ?? 'Todos'} · ${state.contarTipo(t)}'),
                selected: state.tipo == t,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surfaceCard,
                side: BorderSide(color: state.tipo == t ? AppColors.primary : AppColors.outline),
                shape: const StadiumBorder(),
                labelStyle: AppTextStyles.bodySmall.copyWith(
                  color: state.tipo == t ? Colors.white : AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => onElegir(t),
              ),
            ),
        ],
      ),
    );
  }
}
