import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/data/services/repetir_turno_mes_service.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_repetir_mes_accion.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_tabla_acciones.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/cubit/calendario_laboral_cubit.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_bloc.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_event.dart';
import 'package:ambutrack_web/features/turnos/presentation/widgets/turno_form_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Acciones sobre turnos desde el calendario laboral de un trabajador.
/// El calendario se recarga al recibir TurnoCreated/Updated/Deleted.
abstract final class CalendarioTurnoAcciones {
  /// Formulario de nuevo turno para [persona] en [dia]
  static Future<void> crear(BuildContext context, PersonalEntity persona, DateTime dia) {
    debugPrint('📅 Calendario laboral: asignar turno a ${persona.nombreCompleto} el $dia');
    return _formulario(context, TurnoFormDialog(personal: persona, fechaInicio: dia));
  }

  /// Formulario de edición de [turno]
  static Future<void> editar(BuildContext context, TurnoEntity turno) {
    debugPrint('✏️ Calendario laboral: editar turno ${turno.id}');
    return _formulario(context, TurnoFormDialog(turno: turno));
  }

  /// Pide confirmación y elimina [turno]
  static Future<void> eliminar(BuildContext context, TurnoEntity turno) =>
      CuadranteTablaAcciones.eliminarTurno(context, turno);

  /// Repite [turno] de lunes a viernes el resto del mes (sin festivos)
  static Future<void> repetirEnMes(BuildContext context, TurnoEntity turno) {
    final CalendarioLaboralCubit cubit = context.read<CalendarioLaboralCubit>();
    return CuadranteRepetirMesAccion.ejecutar(context, turno, onCreado: cubit.recargar);
  }

  /// Copia [origen] (arrastrado) a [dia]. Si el vehículo ya está ocupado ese
  /// día por otra persona, se copia sin vehículo y se avisa.
  static Future<void> copiar(BuildContext context, TurnoEntity origen, DateTime dia) async {
    final TurnosBloc bloc = context.read<TurnosBloc>();
    try {
      final TurnoEntity nuevo = await RepetirTurnoMesService().copiaEnDia(origen, dia);
      debugPrint('📋 Calendario laboral: copiando turno ${origen.id} al $dia');
      bloc.add(TurnoCreateRequested(nuevo));
      if (origen.idVehiculo != null && nuevo.idVehiculo == null && context.mounted) {
        await showResultDialog(
          context: context,
          title: 'Turno copiado sin vehículo',
          message: 'El vehículo del turno ya está asignado a otra persona ese día. '
              'Edita el turno si quieres asignarle otro.',
          type: ResultType.warning,
        );
      }
    } catch (e) {
      debugPrint('❌ Calendario laboral: error al copiar turno: $e');
      if (context.mounted) {
        await showResultDialog(
          context: context,
          title: 'Error al copiar el turno',
          message: '$e',
          type: ResultType.error,
        );
      }
    }
  }

  static Future<void> _formulario(BuildContext context, TurnoFormDialog formulario) {
    final TurnosBloc bloc = context.read<TurnosBloc>();
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => BlocProvider<TurnosBloc>.value(value: bloc, child: formulario),
    );
  }
}
