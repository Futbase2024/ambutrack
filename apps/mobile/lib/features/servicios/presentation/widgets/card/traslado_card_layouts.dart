import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'traslado_card_partes.dart';

/// Layout vertical para móvil (< 600 px)
class TrasladoCardNarrow extends StatelessWidget {
  const TrasladoCardNarrow({super.key, required this.traslado, required this.estado, required this.color});

  final TrasladoEntity traslado;
  final EstadoTraslado? estado;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: 52,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Flexible(flex: 30, child: CardHora(traslado: traslado, color: color)),
              const SizedBox(width: 6),
              Flexible(flex: 40, child: CardEstado(estado: estado, color: color)),
              const SizedBox(width: 6),
              Flexible(flex: 30, child: CardRequisitos(traslado: traslado)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        CardPaciente(nombre: traslado.pacienteNombre),
        const SizedBox(height: 12),
        _Origen(traslado: traslado),
        const SizedBox(height: 12),
        _Destino(traslado: traslado),
      ],
    );
  }
}

/// Layout horizontal para tablet (≥ 600 px)
class TrasladoCardWide extends StatelessWidget {
  const TrasladoCardWide({super.key, required this.traslado, required this.estado, required this.color});

  final TrasladoEntity traslado;
  final EstadoTraslado? estado;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: 60,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: _CabeceraWide(traslado: traslado, estado: estado, color: color)),
              const SizedBox(width: 10),
              Expanded(child: CardRequisitos(traslado: traslado, grandes: true)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        CardPaciente(nombre: traslado.pacienteNombre),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: _Origen(traslado: traslado)),
            const SizedBox(width: 10),
            Expanded(child: _Destino(traslado: traslado)),
          ],
        ),
      ],
    );
  }
}

class _CabeceraWide extends StatelessWidget {
  const _CabeceraWide({required this.traslado, required this.estado, required this.color});

  final TrasladoEntity traslado;
  final EstadoTraslado? estado;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CardHora(traslado: traslado, color: color, width: 90),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  traslado.codigo ?? '',
                  style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w800, color: AppColors.gray700),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(child: CardEstado(estado: estado, color: color)),
            ],
          ),
        ),
        if (traslado.prioridad <= 3) ...<Widget>[
          const SizedBox(width: 8),
          Container(
            width: 40,
            decoration: const BoxDecoration(color: AppColors.highPriority, shape: BoxShape.circle),
            child: const Icon(Icons.priority_high, size: 24, color: Colors.white, semanticLabel: 'Prioridad alta'),
          ),
        ],
      ],
    );
  }
}

class _Origen extends StatelessWidget {
  const _Origen({required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    return CardUbicacion(
      icono: Icons.trip_origin,
      color: AppColors.success,
      label: 'ORIGEN',
      direccion: traslado.origenCompleto,
      poblacion: traslado.poblacionOrigen,
    );
  }
}

class _Destino extends StatelessWidget {
  const _Destino({required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    return CardUbicacion(
      icono: Icons.location_on,
      color: AppColors.emergency,
      label: 'DESTINO',
      direccion: traslado.destinoCompleto,
      poblacion: traslado.poblacionDestino,
    );
  }
}
