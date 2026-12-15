import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_edicion_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_historial_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/utils/its_asignacion_guard.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/form/its_form_dialog.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/historial/its_historial_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Vehículo sobre el que se registra o consulta la ITS
class ItsVehiculoRef {
  const ItsVehiculoRef({required this.id, required this.matricula, required this.intervaloMeses});

  ItsVehiculoRef.desde(ItsEstadoVehiculoEntity e)
      : id = e.vehiculoId,
        matricula = e.matricula,
        intervaloMeses = e.itsIntervaloMeses;

  final String id;
  final String matricula;
  final int intervaloMeses;
}

/// Apertura de los diálogos del módulo ITS (formulario e historial)
class ItsAcciones {
  const ItsAcciones._();

  /// Abre el formulario (registrar o editar). Devuelve true si se guardó
  static Future<bool> formulario(BuildContext context, ItsVehiculoRef vehiculo, {VehiculoItsEntity? its}) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => BlocProvider<ItsEdicionCubit>(
        create: (BuildContext _) => getIt<ItsEdicionCubit>(),
        child: ItsFormDialog(
          vehiculoId: vehiculo.id,
          matricula: vehiculo.matricula,
          intervaloMeses: vehiculo.intervaloMeses,
          its: its,
        ),
      ),
    );
    if (ok ?? false) {
      ItsAsignacionGuard.invalidar();
    }
    return ok ?? false;
  }

  /// Abre el historial de ITS del vehículo. Devuelve true si hubo cambios
  static Future<bool> historial(BuildContext context, ItsVehiculoRef vehiculo) async {
    final bool? cambios = await showDialog<bool>(
      context: context,
      builder: (BuildContext _) => BlocProvider<ItsHistorialCubit>(
        create: (BuildContext _) => getIt<ItsHistorialCubit>(param1: vehiculo.id)..cargar(),
        child: ItsHistorialDialog(vehiculo: vehiculo),
      ),
    );
    if (cambios ?? false) {
      ItsAsignacionGuard.invalidar();
    }
    return cambios ?? false;
  }
}
