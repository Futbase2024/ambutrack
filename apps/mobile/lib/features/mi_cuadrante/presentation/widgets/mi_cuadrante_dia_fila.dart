import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_jornada.dart';
import 'mi_cuadrante_dia_libre.dart';
import 'mi_turno_tarjeta.dart';

/// Fila de un día: columna de fecha tipo calendario + turnos o "Libre"
class MiCuadranteDiaFila extends StatelessWidget {
  const MiCuadranteDiaFila({
    super.key,
    required this.dia,
    required this.hoy,
    this.fichajes = const <String, FichajeTurno>{},
    this.sinFichaje = const <String>{},
    this.guardia = false,
    this.festivo,
    this.pendiente,
    this.onAcciones,
  });

  final DiaCuadrante dia;
  final DateTime hoy;

  /// Entrada/salida reales por id de turno
  final Map<String, FichajeTurno> fichajes;

  /// Ids de turnos terminados sin ningún fichaje
  final Set<String> sinFichaje;

  /// Sábado, domingo o festivo: sus turnos son guardias
  final bool guardia;

  /// Nombre del festivo del día (si lo es)
  final String? festivo;

  /// Solicitud de ausencia o vacaciones sin aprobar que cubre el día
  final String? pendiente;

  /// Abre las acciones del día (solicitar ausencia...). null = sin acciones
  final VoidCallback? onAcciones;

  @override
  Widget build(BuildContext context) {
    final bool esHoy = dia.fecha == hoy;
    final bool pasado = dia.fecha.isBefore(hoy);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            onTap: onAcciones,
            borderRadius: BorderRadius.circular(12),
            child: _ColumnaFecha(fecha: dia.fecha, esHoy: esHoy, pasado: pasado, festivo: festivo != null),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: dia.libre
                ? GestureDetector(
                    onTap: onAcciones,
                    behavior: HitTestBehavior.opaque,
                    child: MiCuadranteDiaLibre(
                      esHoy: esHoy,
                      motivo: dia.motivoAusencia,
                      pendiente: pendiente,
                      festivo: festivo,
                    ),
                  )
                : Column(
                    children: <Widget>[
                      for (final TurnoEntity t in dia.turnos)
                        Padding(
                          padding: EdgeInsets.only(bottom: t == dia.turnos.last ? 0 : 8),
                          child: MiTurnoTarjeta(
                            turno: t,
                            atenuado: pasado,
                            fichaje: fichajes[t.id],
                            sinFichaje: sinFichaje.contains(t.id),
                            guardia: guardia,
                            festivo: festivo,
                          ),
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
  const _ColumnaFecha({required this.fecha, required this.esHoy, required this.pasado, required this.festivo});

  final DateTime fecha;
  final bool esHoy;
  final bool pasado;

  /// Festivo o domingo: número en rojo
  final bool festivo;

  @override
  Widget build(BuildContext context) {
    final String semana = DateFormat('EEE', 'es_ES').format(fecha).replaceAll('.', '').toUpperCase();
    final bool rojo = festivo || fecha.weekday == DateTime.sunday;
    final Color colorTexto = pasado ? AppColors.gray400 : (rojo ? AppColors.error : AppColors.onSurface);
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
