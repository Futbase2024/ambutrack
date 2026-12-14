import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import 'mi_turno_tarjeta.dart';

/// Fila de un día: columna de fecha tipo calendario + turnos o "Libre"
class MiCuadranteDiaFila extends StatelessWidget {
  const MiCuadranteDiaFila({super.key, required this.dia, required this.hoy});

  final DiaCuadrante dia;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final bool esHoy = dia.fecha == hoy;
    final bool pasado = dia.fecha.isBefore(hoy);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _ColumnaFecha(fecha: dia.fecha, esHoy: esHoy, pasado: pasado),
          const SizedBox(width: 12),
          Expanded(
            child: dia.libre
                ? _Libre(esHoy: esHoy)
                : Column(
                    children: <Widget>[
                      for (final TurnoEntity t in dia.turnos)
                        Padding(
                          padding: EdgeInsets.only(bottom: t == dia.turnos.last ? 0 : 8),
                          child: MiTurnoTarjeta(turno: t, atenuado: pasado),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _ColumnaFecha extends StatelessWidget {
  const _ColumnaFecha({required this.fecha, required this.esHoy, required this.pasado});

  final DateTime fecha;
  final bool esHoy;
  final bool pasado;

  @override
  Widget build(BuildContext context) {
    final String semana = DateFormat('EEE', 'es_ES').format(fecha).replaceAll('.', '').toUpperCase();
    final Color colorTexto = pasado ? AppColors.gray400 : AppColors.onSurface;
    return SizedBox(
      width: 52,
      child: Column(
        children: <Widget>[
          const SizedBox(height: 6),
          Text(
            semana,
            style: AppTextStyles.overline.copyWith(color: esHoy ? AppColors.primary : AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: 4),
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: esHoy ? AppColors.primary : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${fecha.day}',
              style: AppTextStyles.titleSmall.copyWith(color: esHoy ? Colors.white : colorTexto),
            ),
          ),
        ],
      ),
    );
  }
}

class _Libre extends StatelessWidget {
  const _Libre({required this.esHoy});

  final bool esHoy;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.weekend_outlined, size: 18, color: AppColors.gray400),
          const SizedBox(width: 8),
          Text(
            esHoy ? 'Hoy libras' : 'Libre',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}
