import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/alertas_caducidad/presentation/bloc/alertas_caducidad_bloc.dart';
import 'package:ambutrack_web/features/alertas_caducidad/presentation/bloc/alertas_caducidad_state.dart';
import 'package:ambutrack_web/features/alertas_caducidad/presentation/widgets/helpers/alerta_helpers.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Alertas que se listan (las más próximas a caducar)
const int _kMaxAlertas = 5;

/// Alertas de caducidad con semáforo (ITV, seguros, homologaciones, material)
class AlertasCaducidadCard extends StatelessWidget {
  const AlertasCaducidadCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AlertasCaducidadBloc, AlertasCaducidadState>(
      builder: (BuildContext context, AlertasCaducidadState state) {
        final List<AlertaCaducidadEntity> alertas = state.maybeWhen(
          loaded: (List<AlertaCaducidadEntity> a, _, _, _, _) => (List<AlertaCaducidadEntity>.of(a)
                ..sort(
                  (AlertaCaducidadEntity x, AlertaCaducidadEntity y) => x.diasRestantes.compareTo(y.diasRestantes),
                ))
              .take(_kMaxAlertas)
              .toList(),
          orElse: () => const <AlertaCaducidadEntity>[],
        );
        return PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const PanelCardHeader(
                title: 'Alertas de caducidad',
                subtitle: 'ITV, seguros, homologaciones, vida útil y material',
                trailing: _IconoCabecera(),
              ),
              const SizedBox(height: 12),
              if (alertas.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Sin caducidades próximas',
                    style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                )
              else
                for (final AlertaCaducidadEntity a in alertas) _FilaAlerta(alerta: a),
            ],
          ),
        );
      },
    );
  }
}

class _IconoCabecera extends StatelessWidget {
  const _IconoCabecera();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(10)),
      child: const Icon(Icons.verified_user_outlined, size: 20, color: AppColors.warning),
    );
  }
}

class _FilaAlerta extends StatelessWidget {
  const _FilaAlerta({required this.alerta});

  final AlertaCaducidadEntity alerta;

  /// Semáforo: rojo ≤ 7 días, ámbar ≤ 30, verde el resto
  Color get _semaforo {
    if (alerta.diasRestantes <= 7) {
      return AppColors.error;
    }
    return alerta.diasRestantes <= 30 ? AppColors.warning : AppColors.success;
  }

  String get _plazo {
    final int d = alerta.diasRestantes;
    if (d < 0) {
      return 'Vencida';
    }
    if (d == 0) {
      return 'Hoy';
    }
    return d == 1 ? 'Mañana' : 'En $d días';
  }

  @override
  Widget build(BuildContext context) {
    final AlertaTipoConfig tipo = getAlertaTipoConfig(alerta.tipo);
    return InkWell(
      onTap: () => abrirDestinoAlerta(context, alerta),
      borderRadius: BorderRadius.circular(10),
      hoverColor: AppColors.surfacePage,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: <Widget>[
            Container(width: 10, height: 10, decoration: BoxDecoration(color: _semaforo, shape: BoxShape.circle)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${tipo.label} · ${alerta.entidadNombre}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    'Caduca el ${DateFormat('dd/MM/yyyy').format(alerta.fechaCaducidad)}',
                    style: AppTypography.label,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(_plazo, style: AppTypography.label.copyWith(color: _semaforo, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
