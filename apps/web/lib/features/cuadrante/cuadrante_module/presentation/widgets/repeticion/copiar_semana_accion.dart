import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/data/services/repetir_turno_service.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/bloc.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/copiar_semana_dialog.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/repeticion/repeticion_flujo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Copiar la semana visible a una o varias semanas: elegir destino y personal,
/// ver el resumen (sin duplicados, ausencias ni festivos), crear y poder deshacer.
abstract final class CopiarSemanaAccion {
  static Future<void> ejecutar(BuildContext context, CuadranteLoaded state) async {
    final CuadranteBloc bloc = context.read<CuadranteBloc>();
    final BuildContext raiz = Navigator.of(context, rootNavigator: true).context;
    final RepetirTurnoService service = RepetirTurnoService();
    try {
      final CopiarSemanaResult? r = await showDialog<CopiarSemanaResult>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext _) =>
            CopiarSemanaDialog(semanaActual: state.primerDiaSemana, personalConTurnos: state.personalConTurnos),
      );
      if (r == null || !context.mounted) {
        return;
      }
      final PlanRepeticion plan = await service.planificarSemanas(
        lunesOrigen: state.primerDiaSemana,
        lunesDestino: r.semanasDestino,
        saltarFestivos: r.saltarFestivos,
        idPersonal: r.idPersonal,
      );
      if (!context.mounted) {
        return;
      }
      await RepeticionFlujo.confirmarYCrear(
        context: context,
        raiz: raiz,
        service: service,
        plan: plan,
        titulo: 'Copiar semana',
        cabecera: _cabecera(state.primerDiaSemana, r),
        tituloHecho: 'Semana copiada',
        onCambio: () => bloc.add(const CuadranteRefreshRequested()),
      );
    } catch (e) {
      debugPrint('❌ Copiar semana: $e');
      if (raiz.mounted) {
        await RepeticionFlujo.resultado(raiz, 'Error al copiar la semana', '$e', ResultType.error);
      }
    }
  }

  static String _cabecera(DateTime lunesOrigen, CopiarSemanaResult r) {
    final DateFormat f = DateFormat('d MMM', 'es_ES');
    final String quien = r.idPersonal == null ? 'Todo el personal' : '${r.idPersonal!.length} trabajador(es)';
    final String destinos = r.semanasDestino.map(f.format).join(', ');
    return 'Semana del ${f.format(lunesOrigen)} → ${r.semanasDestino.length} semana(s): $destinos\n$quien';
  }
}
