import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/jm_planificar_cubit.dart';

/// Color de cada tipo de cita (punto del calendario y etiqueta de la agenda)
Color colorTipoCita(TipoCitaMantenimiento tipo) {
  return switch (tipo) {
    TipoCitaMantenimiento.revision => AppColors.primary,
    TipoCitaMantenimiento.itv => AppColors.warning,
    TipoCitaMantenimiento.reparacion => AppColors.error,
  };
}

/// Calendario mensual con un punto por tipo de cita en cada día
class JmCalendarioMes extends StatelessWidget {
  const JmCalendarioMes({
    super.key,
    required this.mes,
    required this.diaSeleccionado,
    required this.citas,
    required this.onDia,
    required this.onMes,
  });

  final DateTime mes;
  final DateTime diaSeleccionado;
  final List<CitaMantenimientoEntity> citas;
  final ValueChanged<DateTime> onDia;
  final ValueChanged<int> onMes;

  static const List<String> _diasSemana = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final String titulo = DateFormat('MMMM yyyy', 'es').format(mes);
    return AppTarjeta(
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(onPressed: () => onMes(-1), icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(
                child: Text(
                  '${titulo[0].toUpperCase()}${titulo.substring(1)}',
                  textAlign: TextAlign.center,
                  style: JefaturaTexto.headlineMd,
                ),
              ),
              IconButton(onPressed: () => onMes(1), icon: const Icon(Icons.chevron_right_rounded)),
            ],
          ),
          const _Leyenda(),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              for (final String d in _diasSemana)
                Expanded(
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          _Rejilla(mes: mes, seleccionado: diaSeleccionado, citas: citas, onDia: onDia),
        ],
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      alignment: WrapAlignment.center,
      children: <Widget>[
        for (final TipoCitaMantenimiento t in TipoCitaMantenimiento.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _Punto(color: colorTipoCita(t)),
              const SizedBox(width: 4),
              Text(t.nombre, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
            ],
          ),
      ],
    );
  }
}

class _Rejilla extends StatelessWidget {
  const _Rejilla({required this.mes, required this.seleccionado, required this.citas, required this.onDia});

  final DateTime mes;
  final DateTime seleccionado;
  final List<CitaMantenimientoEntity> citas;
  final ValueChanged<DateTime> onDia;

  @override
  Widget build(BuildContext context) {
    // Lunes de la semana del día 1
    final DateTime inicio = mes.subtract(Duration(days: mes.weekday - 1));
    final DateTime ultimo = DateTime(mes.year, mes.month + 1, 0);
    final int semanas = ((ultimo.difference(inicio).inDays + 1) / 7).ceil();
    return Column(
      children: <Widget>[
        for (int s = 0; s < semanas; s++)
          Row(
            children: <Widget>[
              for (int d = 0; d < 7; d++)
                Expanded(
                  child: _Dia(
                    dia: DateTime(inicio.year, inicio.month, inicio.day + s * 7 + d),
                    mes: mes,
                    seleccionado: seleccionado,
                    citas: citas,
                    onDia: onDia,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Dia extends StatelessWidget {
  const _Dia({
    required this.dia,
    required this.mes,
    required this.seleccionado,
    required this.citas,
    required this.onDia,
  });

  final DateTime dia;
  final DateTime mes;
  final DateTime seleccionado;
  final List<CitaMantenimientoEntity> citas;
  final ValueChanged<DateTime> onDia;

  @override
  Widget build(BuildContext context) {
    final bool delMes = dia.month == mes.month;
    final bool sel = mismoDia(dia, seleccionado);
    final bool hoy = mismoDia(dia, DateTime.now());
    final Set<TipoCitaMantenimiento> tipos = <TipoCitaMantenimiento>{
      for (final CitaMantenimientoEntity c in citas)
        if (mismoDia(c.fecha, dia)) c.tipo,
    };
    final Color texto = sel
        ? Colors.white
        : hoy
        ? AppColors.primary
        : delMes
        ? AppColors.onSurface
        : AppColors.onSurfaceMuted;
    return InkWell(
      onTap: delMes ? () => onDia(dia) : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 44,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: sel ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              '${dia.day}',
              style: AppTextStyles.bodySmall.copyWith(
                color: texto,
                fontWeight: hoy || sel ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                for (final TipoCitaMantenimiento t in tipos)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: _Punto(color: sel ? Colors.white : colorTipoCita(t), tamano: 5),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Punto extends StatelessWidget {
  const _Punto({required this.color, this.tamano = 8});

  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
