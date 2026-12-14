import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_leyenda.dart';
import 'package:flutter/material.dart';

/// Panel lateral: totales del periodo visible, saldos del año y leyenda
class CalendarioResumenPanel extends StatelessWidget {
  const CalendarioResumenPanel({
    required this.periodo,
    required this.anio,
    required this.resumen,
    required this.saldos,
    this.compacto = false,
    super.key,
  });

  /// "Diciembre 2026" o "Año 2026"
  final String periodo;
  final int anio;
  final ResumenCalendario resumen;
  final List<SaldoAusenciaEntity> saldos;

  /// Debajo del calendario: ancho completo y sin scroll propio
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final ResumenCalendario r = resumen;
    return Container(
      width: compacto ? null : 290,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gray200),
      ),
      child: ListView(
        shrinkWrap: compacto,
        physics: compacto ? const NeverScrollableScrollPhysics() : null,
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(
            periodo,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
          const _Seccion('Jornada'),
          _Dato('Turnos entre semana', '${r.diasTurno}'),
          _Dato('Guardias (sáb, dom y festivos)', '${r.guardias}', color: AppColors.turnoGuardia),
          _Dato('Días libres', '${r.diasLibres}'),
          if (r.diasConIncidencias > 0)
            _Dato('Días con incidencias de fichaje', '${r.diasConIncidencias}', color: AppColors.warning),
          const _Seccion('Horas'),
          _Dato('Planificadas', CalendarioEstilo.horas(r.planificado)),
          _Dato('Fichadas', CalendarioEstilo.horas(r.fichado)),
          _Dato(
            'Diferencia hasta hoy',
            CalendarioEstilo.diferencia(r.diferencia),
            color: CalendarioEstilo.colorDiferencia(r.diferencia),
          ),
          const _Seccion('Ausencias'),
          if (r.diasVacaciones == 0 && r.diasAusencia == 0) const _Dato('Sin ausencias', ''),
          if (r.diasVacaciones > 0) _Dato('Vacaciones', _dias(r.diasVacaciones), color: AppColors.info),
          for (final MapEntry<String, int> e in r.ausenciasPorMotivo.entries) _Dato(e.key, _dias(e.value)),
          if (saldos.isNotEmpty) ...<Widget>[
            _Seccion('Saldos $anio'),
            for (final SaldoAusenciaEntity s in saldos) _SaldoFila(saldo: s),
          ],
          const _Seccion('Leyenda'),
          const CalendarioLeyenda(),
        ],
      ),
    );
  }

  static String _dias(int n) => n == 1 ? '1 día' : '$n días';
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.titulo);

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(
        titulo.toUpperCase(),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: AppColors.gray500),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.etiqueta, this.valor, {this.color});

  final String etiqueta;
  final String valor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(etiqueta, style: const TextStyle(fontSize: 13, color: AppColors.gray700)),
          ),
          Text(
            valor,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color ?? AppColors.gray900),
          ),
        ],
      ),
    );
  }
}

/// "Vacaciones · 18 de 30 días" con barra de progreso y lo que queda
class _SaldoFila extends StatelessWidget {
  const _SaldoFila({required this.saldo});

  final SaldoAusenciaEntity saldo;

  @override
  Widget build(BuildContext context) {
    final SaldoAusenciaEntity s = saldo;
    final double progreso = s.diasTotales <= 0 ? 0 : (s.diasAprobados / s.diasTotales).clamp(0, 1).toDouble();
    final Color color = s.esVacaciones ? AppColors.info : AppColors.warning;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.nombre,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray800),
                ),
              ),
              Text(
                '${s.diasAprobados} de ${s.diasTotales}',
                style: const TextStyle(fontSize: 12, color: AppColors.gray600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progreso,
              minHeight: 6,
              color: color,
              backgroundColor: AppColors.gray100,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            s.diasPendientes > 0
                ? 'Quedan ${s.diasDisponibles} · ${s.diasPendientes} pendientes de aprobar'
                : 'Quedan ${s.diasDisponibles}',
            style: const TextStyle(fontSize: 11, color: AppColors.gray500),
          ),
        ],
      ),
    );
  }
}
