import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_turno_acciones.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:flutter/material.dart';

/// Menú contextual de un día del calendario laboral
abstract final class CalendarioDiaMenu {
  static Future<void> mostrar({
    required BuildContext context,
    required Offset posicion,
    required DiaLaboral dia,
    required PersonalEntity persona,
  }) async {
    final List<PopupMenuEntry<VoidCallback>> items = <PopupMenuEntry<VoidCallback>>[
      for (final TurnoEntity t in dia.turnos) ..._itemsTurno(context, t, varios: dia.turnos.length > 1),
      if (dia.turnos.isNotEmpty) const PopupMenuDivider(),
      _item(
        icono: Icons.add_circle_outline,
        texto: dia.turnos.isEmpty ? 'Asignar turno' : 'Añadir otro turno',
        color: AppColors.primary,
        accion: () => CalendarioTurnoAcciones.crear(context, persona, dia.fecha),
      ),
    ];
    final VoidCallback? accion = await showMenu<VoidCallback>(
      context: context,
      position: RelativeRect.fromLTRB(posicion.dx, posicion.dy, posicion.dx, posicion.dy),
      items: items,
    );
    accion?.call();
  }

  /// Editar, repetir en el mes y eliminar un turno del día
  static List<PopupMenuEntry<VoidCallback>> _itemsTurno(BuildContext context, TurnoEntity t, {required bool varios}) {
    final String sufijo = varios ? ' ${CalendarioEstilo.horarioTurno(t)}' : '';
    return <PopupMenuEntry<VoidCallback>>[
      _item(
        icono: Icons.edit_outlined,
        texto: 'Editar turno$sufijo',
        color: AppColors.secondaryLight,
        accion: () => CalendarioTurnoAcciones.editar(context, t),
      ),
      _item(
        icono: Icons.event_repeat,
        texto: 'Repetir resto del mes (lun–vie)$sufijo',
        color: AppColors.primary,
        accion: () => CalendarioTurnoAcciones.repetirEnMes(context, t),
      ),
      _item(
        icono: Icons.delete_outline,
        texto: 'Eliminar turno$sufijo',
        color: AppColors.error,
        accion: () => CalendarioTurnoAcciones.eliminar(context, t),
      ),
    ];
  }

  static PopupMenuItem<VoidCallback> _item({
    required IconData icono,
    required String texto,
    required Color color,
    required VoidCallback accion,
  }) {
    return PopupMenuItem<VoidCallback>(
      value: accion,
      height: 40,
      child: Row(
        children: <Widget>[
          Icon(icono, size: 18, color: color),
          const SizedBox(width: 10),
          Text(texto, style: const TextStyle(fontSize: 13, color: AppColors.gray800)),
        ],
      ),
    );
  }
}
