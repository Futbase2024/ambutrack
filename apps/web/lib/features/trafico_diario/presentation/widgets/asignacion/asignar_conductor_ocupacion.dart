import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/evaluador_candidatos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:material_ui/material_ui.dart';

/// Tramo de la barra de ocupación (un traslado)
class _Tramo {
  const _Tramo(this.inicio, this.fin, {required this.nuevo});

  final DateTime inicio;
  final DateTime fin;
  final bool nuevo;
}

/// Barra con el turno del conductor: sus traslados en azul y los que se
/// van a asignar resaltados (verde, o naranja si chocan)
class OcupacionTurnoBar extends StatelessWidget {
  const OcupacionTurnoBar({
    required this.recurso,
    required this.asignados,
    required this.objetivos,
    required this.evaluador,
    required this.conAvisos,
    super.key,
  });

  final RecursoTurno recurso;
  final List<TrasladoEntity> asignados;
  final List<TrasladoEntity> objetivos;
  final EvaluadorCandidatos evaluador;
  final bool conAvisos;

  List<_Tramo> _tramos() {
    _Tramo? tramo(TrasladoEntity t, {required bool nuevo}) {
      final DateTime? h = t.horaProgramada?.toLocal();
      return h == null ? null : _Tramo(h, h.add(evaluador.duracion(t)), nuevo: nuevo);
    }

    return <_Tramo>[
      for (final TrasladoEntity t in asignados) ?tramo(t, nuevo: false),
      for (final TrasladoEntity t in objetivos) ?tramo(t, nuevo: true),
    ];
  }

  /// Rango visible: el turno, ampliado si algún traslado queda fuera
  (DateTime, DateTime)? _rango(List<_Tramo> tramos) {
    DateTime? a = recurso.inicio?.toLocal();
    DateTime? b = recurso.fin?.toLocal();
    for (final _Tramo t in tramos) {
      a = a == null || t.inicio.isBefore(a) ? t.inicio : a;
      b = b == null || t.fin.isAfter(b) ? t.fin : b;
    }
    if (a == null || b == null || !b.isAfter(a)) {
      return null;
    }
    return (a, b);
  }

  @override
  Widget build(BuildContext context) {
    final List<_Tramo> tramos = _tramos();
    final (DateTime, DateTime)? rango = _rango(tramos);
    if (rango == null) {
      return const SizedBox.shrink();
    }
    final (DateTime inicio, DateTime fin) = rango;
    final double total = fin.difference(inicio).inMinutes.toDouble();
    final Color colorNuevo = conAvisos ? AppColors.warning : AppColors.success;
    return Tooltip(
      message: '${EvaluadorCandidatos.hhmm(inicio)} – ${EvaluadorCandidatos.hhmm(fin)}',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          double x(DateTime d) => c.maxWidth * d.difference(inicio).inMinutes / total;
          return Container(
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.gray100,
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: AppColors.gray200, width: 0.5),
            ),
            child: Stack(
              children: <Widget>[
                for (final _Tramo t in tramos)
                  Positioned(
                    left: x(t.inicio),
                    width: (x(t.fin) - x(t.inicio)).clamp(3.0, c.maxWidth),
                    top: 0,
                    bottom: 0,
                    child: ColoredBox(color: t.nuevo ? colorNuevo : AppColors.primary.withValues(alpha: 0.55)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
