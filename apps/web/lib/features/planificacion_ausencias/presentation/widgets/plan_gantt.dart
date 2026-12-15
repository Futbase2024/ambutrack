import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/models/plan_franja.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/widgets/plan_gantt_barra.dart';
import 'package:material_ui/material_ui.dart';

const double _kAnchoNombre = 240;
const double _kAltoFila = 44;
const List<String> _kIniciales = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];

/// Fila del Gantt: un trabajador con sus franjas del mes
class PlanGanttFila {
  const PlanGanttFila({required this.nombre, required this.franjas});

  final String nombre;
  final List<PlanFranja> franjas;
}

/// Calendario Gantt mensual: una fila por trabajador y una columna por día
class PlanGantt extends StatelessWidget {
  const PlanGantt({required this.mes, required this.filas, required this.onTapFranja, super.key});

  /// Primer día del mes mostrado
  final DateTime mes;
  final List<PlanGanttFila> filas;
  final void Function(PlanFranja franja, String nombre) onTapFranja;

  @override
  Widget build(BuildContext context) {
    final int dias = DateUtils.getDaysInMonth(mes.year, mes.month);
    return PanelCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Cabecera(mes: mes, dias: dias),
          Expanded(
            child: filas.isEmpty
                ? Center(
                    child: Text(
                      'Nadie tiene vacaciones ni ausencias este mes',
                      style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  )
                : ListView.builder(
                    itemCount: filas.length,
                    itemBuilder: (BuildContext _, int i) => _Fila(
                      fila: filas[i],
                      mes: mes,
                      dias: dias,
                      par: i.isEven,
                      onTapFranja: onTapFranja,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.mes, required this.dias});

  final DateTime mes;
  final int dias;

  @override
  Widget build(BuildContext context) {
    final DateTime hoy = DateUtils.dateOnly(DateTime.now());
    return Container(
      height: 48,
      decoration: const BoxDecoration(
        color: AppColors.surfaceSubtle,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: _kAnchoNombre,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(border: Border(right: BorderSide(color: AppColors.outline))),
            child: Text('TRABAJADOR', style: AppTypography.tableHeader.copyWith(color: AppColors.onSurfaceMuted)),
          ),
          for (int d = 1; d <= dias; d++)
            Expanded(
              child: _DiaCabecera(fecha: DateTime(mes.year, mes.month, d), hoy: hoy),
            ),
        ],
      ),
    );
  }
}

class _DiaCabecera extends StatelessWidget {
  const _DiaCabecera({required this.fecha, required this.hoy});

  final DateTime fecha;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final bool esHoy = fecha == hoy;
    final bool finde = fecha.weekday >= DateTime.saturday;
    final Color color = esHoy ? AppColors.primary : (finde ? AppColors.disabled : AppColors.onSurfaceMuted);
    return Container(
      color: esHoy ? AppColors.primarySoft : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(_kIniciales[fecha.weekday - 1], style: AppTypography.label.copyWith(color: color, fontSize: 10)),
          Text(
            '${fecha.day}',
            style: AppTypography.monoSm.copyWith(color: color, fontWeight: esHoy ? FontWeight.w700 : FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.fila,
    required this.mes,
    required this.dias,
    required this.par,
    required this.onTapFranja,
  });

  final PlanGanttFila fila;
  final DateTime mes;
  final int dias;
  final bool par;
  final void Function(PlanFranja franja, String nombre) onTapFranja;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _kAltoFila,
      decoration: BoxDecoration(
        color: par ? Colors.white : AppColors.surfacePage,
        border: const Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: _kAnchoNombre,
            height: _kAltoFila,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(border: Border(right: BorderSide(color: AppColors.outline))),
            child: Text(
              fila.nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext _, BoxConstraints c) => _Pista(
                fila: fila,
                mes: mes,
                dias: dias,
                anchoDia: c.maxWidth / dias,
                onTapFranja: onTapFranja,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fondo con los fines de semana sombreados y las barras posicionadas por día
class _Pista extends StatelessWidget {
  const _Pista({
    required this.fila,
    required this.mes,
    required this.dias,
    required this.anchoDia,
    required this.onTapFranja,
  });

  final PlanGanttFila fila;
  final DateTime mes;
  final int dias;
  final double anchoDia;
  final void Function(PlanFranja franja, String nombre) onTapFranja;

  @override
  Widget build(BuildContext context) {
    final DateTime primero = DateTime(mes.year, mes.month);
    final DateTime ultimo = DateTime(mes.year, mes.month, dias);
    return Stack(
      children: <Widget>[
        for (int d = 1; d <= dias; d++)
          if (DateTime(mes.year, mes.month, d).weekday >= DateTime.saturday)
            Positioned(
              left: (d - 1) * anchoDia,
              top: 0,
              bottom: 0,
              width: anchoDia,
              child: const ColoredBox(color: AppColors.surfaceSubtle),
            ),
        for (final PlanFranja f in fila.franjas)
          () {
            final DateTime ini = DateUtils.dateOnly(f.inicio).isBefore(primero) ? primero : DateUtils.dateOnly(f.inicio);
            final DateTime fin = DateUtils.dateOnly(f.fin).isAfter(ultimo) ? ultimo : DateUtils.dateOnly(f.fin);
            final int diasVisibles = fin.difference(ini).inDays + 1;
            return Positioned(
              left: (ini.day - 1) * anchoDia + 1,
              width: diasVisibles * anchoDia - 2,
              top: 10,
              height: 24,
              child: PlanGanttBarra(franja: f, onTap: () => onTapFranja(f, fila.nombre)),
            );
          }(),
      ],
    );
  }
}
