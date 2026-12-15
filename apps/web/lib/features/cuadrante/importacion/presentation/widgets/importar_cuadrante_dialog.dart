import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_state.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/importacion_formato.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/importar_cuadrante_partes.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/paso_archivo.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/paso_personas.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/paso_vehiculos.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/paso_vista_previa.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Abre el asistente "Importar mes". Devuelve true si se importó algo.
Future<bool?> mostrarImportarCuadranteDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<ImportacionCuadranteCubit>(
      create: (BuildContext _) => getIt<ImportacionCuadranteCubit>()..iniciar(),
      child: const ImportarCuadranteDialog(),
    ),
  );
}

/// Diálogo del asistente de importación del cuadrante mensual
class ImportarCuadranteDialog extends StatelessWidget {
  const ImportarCuadranteDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<ImportacionCuadranteCubit, ImportacionCuadranteState>(
      listenWhen: (ImportacionCuadranteState a, ImportacionCuadranteState b) =>
          (b.error != null && a.error != b.error) || (a.operacion != b.operacion),
      listener: _escuchar,
      child: Dialog(
        insetPadding: const EdgeInsets.all(AppSizes.paddingLarge),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180, maxHeight: 760),
            child: const Column(
              children: <Widget>[
                ImportacionCabecera(),
                Divider(height: 1, color: AppColors.outline),
                Expanded(child: _CuerpoPaso()),
                Divider(height: 1, color: AppColors.outline),
                ImportacionPie(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _escuchar(BuildContext context, ImportacionCuadranteState state) async {
    final String? error = state.error;
    if (error != null) {
      await showResultDialog(context: context, title: 'No se pudo completar', message: error, type: ResultType.error);
      return;
    }
    final ResultadoImportacionCuadrante? r = state.resultado;
    if (state.operacion == OperacionImportacion.importada && r != null) {
      await showResultDialog(
        context: context,
        title: 'Cuadrante importado',
        message:
            '${ImportacionFormato.mes(state.anio, state.mes)}: ${r.turnos} turnos y ${r.ausencias} ausencias '
            'creados${r.turnosSustituidos > 0 ? '; ${r.turnosSustituidos} turnos anteriores sustituidos' : ''}.',
        type: ResultType.success,
      );
      if (context.mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }
}

class _CuerpoPaso extends StatelessWidget {
  const _CuerpoPaso();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportacionCuadranteCubit, ImportacionCuadranteState>(
      buildWhen: (ImportacionCuadranteState a, ImportacionCuadranteState b) =>
          a.paso != b.paso || a.datos != b.datos || a.operacion != b.operacion,
      builder: (BuildContext context, ImportacionCuadranteState state) {
        if (state.datos == null && state.ocupado) {
          return const AppLoadingIndicator(message: 'Cargando plantillas y personal...');
        }
        if (state.operacion == OperacionImportacion.importando) {
          return const AppLoadingIndicator(message: 'Importando cuadrante...', icon: Icons.upload_file);
        }
        return switch (state.paso) {
          PasoImportacion.archivo => const PasoArchivo(),
          PasoImportacion.personas => const PasoPersonas(),
          PasoImportacion.vehiculos => const PasoVehiculos(),
          PasoImportacion.vistaPrevia => const PasoVistaPrevia(),
        };
      },
    );
  }
}

/// Pide confirmación y lanza la importación
Future<void> confirmarImportacion(BuildContext context) async {
  final ImportacionCuadranteCubit cubit = context.read<ImportacionCuadranteCubit>();
  final ImportacionCuadranteState state = cubit.state;
  final int sustituidos = state.turnosExistentes.values.fold<int>(0, (int a, int b) => a + b);
  final bool? ok = await showConfirmationDialog(
    context: context,
    title: 'Importar ${ImportacionFormato.mes(state.anio, state.mes)}',
    message:
        'Se crearán los turnos y ausencias de la vista previa. '
        'Si algo sale mal, la importación se puede deshacer.',
    confirmText: 'Importar',
    icon: Icons.upload_file,
    iconColor: AppColors.primary,
    confirmButtonColor: AppColors.primary,
    dobleConfirmacion: false,
    itemDetails: <String, String>{
      'Personas': '${state.propuesta?.personalIds.length ?? 0}',
      'Turnos': '${state.propuesta?.turnos.length ?? 0}',
      'Ausencias': '${state.propuesta?.ausencias.length ?? 0}',
      'Personas con vehículo': '${state.vehiculos.length} de ${state.personasConTurnos.length}',
    },
    warningMessage: sustituidos > 0
        ? 'Se sustituirán $sustituidos turnos ya planificados de estas personas en el mes. '
              'Podrás deshacer la importación.'
        : null,
  );
  if (ok == true) {
    await cubit.importar();
  }
}
