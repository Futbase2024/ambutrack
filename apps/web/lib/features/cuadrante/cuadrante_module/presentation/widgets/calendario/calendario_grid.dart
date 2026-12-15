import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_state.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/calendario/calendario_dia_cell.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:material_ui/material_ui.dart';

/// Rejilla mensual (lunes a domingo) con una celda por día
class CalendarioGrid extends StatelessWidget {
  const CalendarioGrid({required this.mes, required this.state, required this.periodo, super.key});

  final DateTime mes;
  final CoberturaState state;
  final CoberturaPeriodo periodo;

  /// Semanas del mes: listas de 7 fechas (null = fuera del mes)
  List<List<DateTime?>> _semanas() {
    final DateTime primero = DateTime(mes.year, mes.month);
    final int diasMes = DateTime(mes.year, mes.month + 1, 0).day;
    final List<DateTime?> celdas = <DateTime?>[
      for (int i = 1; i < primero.weekday; i++) null,
      for (int d = 1; d <= diasMes; d++) DateTime(mes.year, mes.month, d),
    ];
    while (celdas.length % 7 != 0) {
      celdas.add(null);
    }
    return <List<DateTime?>>[
      for (int i = 0; i < celdas.length; i += 7) celdas.sublist(i, i + 7),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final DateTime hoy = DateTime.now();
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingSmall),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        children: <Widget>[
          const _CabeceraDias(),
          const SizedBox(height: AppSizes.spacingXs),
          for (final List<DateTime?> semana in _semanas())
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final DateTime? fecha in semana)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: fecha == null
                            ? const SizedBox.shrink()
                            : CalendarioDiaCell(
                                dia: periodo.dia(fecha),
                                fecha: fecha,
                                modo: state.modo,
                                dotacionVista: state.dotacionVista,
                                seleccionado: _mismoDia(state.fechaSeleccionada, fecha),
                                esHoy: _mismoDia(hoy, fecha),
                                pasado: fecha.isBefore(DateTime(hoy.year, hoy.month, hoy.day)),
                              ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static bool _mismoDia(DateTime? a, DateTime b) =>
      a != null && a.year == b.year && a.month == b.month && a.day == b.day;
}

class _CabeceraDias extends StatelessWidget {
  const _CabeceraDias();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.spacingSmall),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < 7; i++)
            Expanded(
              child: Text(
                CoberturaEstilos.diasCortos[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: i >= 5 ? AppColors.gray500 : AppColors.gray700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
