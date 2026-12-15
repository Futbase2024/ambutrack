import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/cubit/calendario_laboral_cubit.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_dia_celda.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_dia_menu.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_turno_acciones.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Celda del mes con acciones:
/// clic → menú (asignar, editar, repetir, eliminar) · arrastrar el turno → copiarlo a otro día
class CalendarioDiaInteractiva extends StatelessWidget {
  const CalendarioDiaInteractiva({required this.dia, required this.hoy, super.key});

  final DiaLaboral dia;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final PersonalEntity? persona = context.select((CalendarioLaboralCubit c) => c.state.persona);
    if (persona == null) {
      return CalendarioDiaCelda(dia: dia, hoy: hoy);
    }
    return DragTarget<TurnoEntity>(
      onWillAcceptWithDetails: (DragTargetDetails<TurnoEntity> d) => !_esMismoDia(d.data),
      onAcceptWithDetails: (DragTargetDetails<TurnoEntity> d) =>
          CalendarioTurnoAcciones.copiar(context, d.data, dia.fecha),
      builder: (BuildContext context, List<TurnoEntity?> candidatos, List<dynamic> _) {
        final Widget celda = _CeldaPulsable(dia: dia, hoy: hoy, persona: persona, destino: candidatos.isNotEmpty);
        if (dia.turnos.isEmpty) {
          return celda;
        }
        return Draggable<TurnoEntity>(
          data: dia.turnos.first,
          feedback: _ArrastreFeedback(dia: dia),
          childWhenDragging: Opacity(opacity: 0.4, child: celda),
          child: celda,
        );
      },
    );
  }

  bool _esMismoDia(TurnoEntity t) {
    final DateTime f = t.fechaInicio.toLocal();
    return DateTime(f.year, f.month, f.day) == dia.fecha;
  }
}

/// Celda con cursor de clic, menú de acciones y resalte al soltar encima
class _CeldaPulsable extends StatelessWidget {
  const _CeldaPulsable({required this.dia, required this.hoy, required this.persona, required this.destino});

  final DiaLaboral dia;
  final DateTime hoy;
  final PersonalEntity persona;

  /// Hay un turno arrastrándose encima
  final bool destino;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (TapUpDetails d) => CalendarioDiaMenu.mostrar(
          context: context,
          posicion: d.globalPosition,
          dia: dia,
          persona: persona,
        ),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: destino ? Border.all(color: AppColors.primary, width: 2) : null,
            color: destino ? AppColors.primary.withValues(alpha: 0.06) : null,
          ),
          child: CalendarioDiaCelda(dia: dia, hoy: hoy),
        ),
      ),
    );
  }
}

/// Etiqueta que acompaña al cursor mientras se arrastra un turno
class _ArrastreFeedback extends StatelessWidget {
  const _ArrastreFeedback({required this.dia});

  final DiaLaboral dia;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border(left: BorderSide(color: CalendarioEstilo.color(dia), width: 3)),
          boxShadow: <BoxShadow>[BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8)],
        ),
        child: Text(
          'Copiar ${CalendarioEstilo.horario(dia)}',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray800),
        ),
      ),
    );
  }
}
