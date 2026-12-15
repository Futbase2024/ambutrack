import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/data/services/repetir_turno_service.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/repeticion/repeticion_flujo.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/repeticion/repetir_turno_dialog.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Repetir un turno: el usuario elige periodo, días de la semana y festivos;
/// se muestra un resumen, se crean los turnos y se ofrece "Deshacer".
/// `onCreado` se llama tras crear o deshacer (para refrescar la pantalla).
abstract final class RepetirTurnoAccion {
  static Future<void> ejecutar(BuildContext context, TurnoEntity turno, {required VoidCallback onCreado}) async {
    final RepetirTurnoService service = RepetirTurnoService();
    // La celda puede reconstruirse al refrescar: los diálogos finales van sobre el navegador
    final BuildContext raiz = Navigator.of(context, rootNavigator: true).context;
    try {
      final OpcionesRepeticion? opciones = await showRepetirTurnoDialog(context: context, turno: turno);
      if (opciones == null || !context.mounted) {
        return;
      }
      final PlanRepeticion plan = await service.planificar(turno, opciones);
      if (!context.mounted) {
        return;
      }
      await RepeticionFlujo.confirmarYCrear(
        context: context,
        raiz: raiz,
        service: service,
        plan: plan,
        titulo: 'Repetir turno',
        cabecera: _cabecera(turno, opciones),
        tituloHecho: 'Turno repetido',
        onCambio: onCreado,
      );
    } catch (e) {
      debugPrint('❌ Repetir turno: $e');
      if (raiz.mounted) {
        await RepeticionFlujo.resultado(raiz, 'Error al repetir el turno', '$e', ResultType.error);
      }
    }
  }

  static String _cabecera(TurnoEntity turno, OpcionesRepeticion opciones) {
    final DateFormat f = DateFormat('d MMM', 'es_ES');
    return '${turno.nombrePersonal}\n'
        '${turno.horaInicio} - ${turno.horaFin} · ${_textoDias(opciones.diasSemana)} '
        '(${f.format(opciones.desde)} – ${f.format(opciones.hasta)})';
  }

  /// "de lunes a viernes", "todos los días" o "L, X, V"
  static String _textoDias(Set<int> dias) {
    if (dias.length == 7) {
      return 'todos los días';
    }
    if (dias.length == 5 && dias.containsAll(OpcionesRepeticion.laborables)) {
      return 'de lunes a viernes';
    }
    const List<String> letras = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    return (dias.toList()..sort()).map((int d) => letras[d - 1]).join(', ');
  }
}
