import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'mi_cuadrante_celda_dia.dart';

/// Rejilla mensual lunes-domingo. En modo [mini] (vista anual) las celdas
/// solo muestran el número coloreado según el turno.
class MiCuadranteCalendario extends StatelessWidget {
  const MiCuadranteCalendario({
    super.key,
    required this.mes,
    required this.porDia,
    required this.hoy,
    this.seleccionado,
    this.onSeleccionar,
    this.motivoDe,
    this.esDiaDeGuardia,
    this.mini = false,
  });

  final DateTime mes;
  final Map<DateTime, List<TurnoEntity>> porDia;
  final DateTime hoy;
  final DateTime? seleccionado;
  final ValueChanged<DateTime>? onSeleccionar;

  /// Motivo de ausencia de un día (baja, vacaciones...) o null
  final String? Function(DateTime dia)? motivoDe;

  /// Sábado, domingo o festivo (sus turnos se pintan como guardia)
  final bool Function(DateTime dia)? esDiaDeGuardia;
  final bool mini;

  static const List<String> _iniciales = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final List<DateTime?> celdas = celdasMes(mes);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final bool ancho = !mini && c.maxWidth / 7 >= 72;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                for (final String d in _iniciales)
                  Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: (mini ? AppTextStyles.overline.copyWith(fontSize: 9) : AppTextStyles.overline)
                            .copyWith(color: AppColors.onSurfaceMuted),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: mini ? 2 : 6),
            for (int f = 0; f < celdas.length ~/ 7; f++)
              Row(
                children: <Widget>[
                  for (final DateTime? dia in celdas.sublist(f * 7, f * 7 + 7))
                    Expanded(child: _Celda(cal: this, dia: dia, ancho: ancho)),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _Celda extends StatelessWidget {
  const _Celda({required this.cal, required this.dia, required this.ancho});

  final MiCuadranteCalendario cal;
  final DateTime? dia;
  final bool ancho;

  @override
  Widget build(BuildContext context) {
    final DateTime? d = dia;
    if (d == null) {
      return SizedBox(height: cal.mini ? 20 : 74);
    }
    final List<TurnoEntity> turnos = cal.porDia[d] ?? const <TurnoEntity>[];
    final String? motivo = turnos.isEmpty ? cal.motivoDe?.call(d) : null;
    final bool guardia = cal.esDiaDeGuardia?.call(d) ?? false;
    if (cal.mini) {
      return MiCuadranteCeldaMini(
        dia: d,
        turnos: turnos,
        esHoy: d == cal.hoy,
        ausente: motivo != null,
        guardia: guardia,
      );
    }
    final ValueChanged<DateTime>? onSeleccionar = cal.onSeleccionar;
    return MiCuadranteCeldaDia(
      dia: d,
      turnos: turnos,
      esHoy: d == cal.hoy,
      pasado: d.isBefore(cal.hoy),
      seleccionado: d == cal.seleccionado,
      mostrarHoras: ancho,
      motivo: motivo,
      guardia: guardia,
      onTap: onSeleccionar == null ? null : () => onSeleccionar(d),
    );
  }
}

/// Celdas del mes en semanas completas: null = hueco fuera del mes
List<DateTime?> celdasMes(DateTime mes) {
  final DateTime primero = DateTime(mes.year, mes.month);
  final int diasMes = DateTime(mes.year, mes.month + 1, 0).day;
  final int huecos = primero.weekday - DateTime.monday;
  final List<DateTime?> celdas = <DateTime?>[
    for (int i = 0; i < huecos; i++) null,
    for (int d = 1; d <= diasMes; d++) DateTime(mes.year, mes.month, d),
  ];
  while (celdas.length % 7 != 0) {
    celdas.add(null);
  }
  return celdas;
}
