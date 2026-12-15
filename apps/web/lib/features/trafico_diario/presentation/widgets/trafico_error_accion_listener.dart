import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_bloc.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_state.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/utils/its_asignacion_guard.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Muestra un diálogo cuando falla una acción de la planificación (p. ej. el
/// trigger de la BD rechaza asignar un vehículo con la ITS caducada).
class TraficoErrorAccionListener extends StatelessWidget {
  const TraficoErrorAccionListener({required this.child, super.key});

  final Widget child;

  static String? _error(TraficoDiarioState s) => s.maybeWhen(
    loaded: (List<TrasladoEntity> t, String q, String? e, String? c, bool r, bool g, DateTime? h, String? error) =>
        error,
    orElse: () => null,
  );

  @override
  Widget build(BuildContext context) {
    return BlocListener<TraficoDiarioBloc, TraficoDiarioState>(
      listenWhen: (TraficoDiarioState antes, TraficoDiarioState ahora) =>
          _error(ahora) != null && _error(ahora) != _error(antes),
      listener: (BuildContext context, TraficoDiarioState state) {
        final String mensaje = _error(state)!;
        if (ItsAsignacionGuard.esErrorIts(mensaje)) {
          ItsAsignacionGuard.mostrarErrorIts(context, mensaje);
          return;
        }
        showResultDialog(
          context: context,
          title: 'No se pudo completar la asignación',
          message: mensaje,
          type: ResultType.error,
        );
      },
      child: child,
    );
  }
}
