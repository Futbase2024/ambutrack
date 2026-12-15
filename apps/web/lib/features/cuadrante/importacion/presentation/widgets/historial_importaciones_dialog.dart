import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/historial_importaciones_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/importacion_formato.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Abre el historial de importaciones. Devuelve true si se deshizo alguna.
Future<bool?> mostrarHistorialImportacionesDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<HistorialImportacionesCubit>(
      create: (BuildContext _) => getIt<HistorialImportacionesCubit>()..cargar(),
      child: const HistorialImportacionesDialog(),
    ),
  );
}

/// Importaciones del cuadrante con la opción de deshacer la última de cada mes
class HistorialImportacionesDialog extends StatelessWidget {
  const HistorialImportacionesDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<HistorialImportacionesCubit, HistorialImportacionesState>(
      listenWhen: (HistorialImportacionesState a, HistorialImportacionesState b) =>
          b.error != null || b.deshecha != null,
      listener: _escuchar,
      child: Dialog(
        insetPadding: const EdgeInsets.all(AppSizes.paddingLarge),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860, maxHeight: 640),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _Cabecera(),
                Divider(height: 1, color: AppColors.outline),
                Flexible(child: _Lista()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _escuchar(BuildContext context, HistorialImportacionesState state) async {
    final String? error = state.error;
    final ImportacionCuadranteEntity? deshecha = state.deshecha;
    if (error != null) {
      await showResultDialog(context: context, title: 'No se pudo completar', message: error, type: ResultType.error);
    } else if (deshecha != null) {
      await showResultDialog(
        context: context,
        title: 'Importación deshecha',
        message:
            '${ImportacionFormato.mes(deshecha.anio, deshecha.mes)}: se han quitado los turnos y ausencias '
            'importados${deshecha.numTurnosSustituidos > 0 ? ' y han vuelto los turnos que había antes' : ''}.',
        type: ResultType.success,
      );
    }
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    final HistorialImportacionesState state = context.watch<HistorialImportacionesCubit>().state;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingLarge, AppSizes.padding, AppSizes.padding, AppSizes.padding),
      child: Row(
        children: <Widget>[
          const Icon(Icons.history, color: AppColors.primary),
          const SizedBox(width: AppSizes.spacingSmall),
          const Expanded(
            child: Text(
              'Importaciones del cuadrante',
              style: TextStyle(fontSize: AppSizes.fontLarge, fontWeight: FontWeight.w700, color: AppColors.gray900),
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            icon: const Icon(Icons.close),
            onPressed: state.deshaciendoId != null || state.eliminandoId != null
                ? null
                : () => Navigator.of(context).pop(state.huboCambios),
          ),
        ],
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista();

  @override
  Widget build(BuildContext context) {
    final HistorialImportacionesState state = context.watch<HistorialImportacionesCubit>().state;
    if (state.cargando && state.importaciones.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AppSizes.paddingXl),
        child: AppLoadingIndicator(message: 'Cargando importaciones...'),
      );
    }
    if (state.importaciones.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AppSizes.paddingXl),
        child: Text('Todavía no se ha importado ningún cuadrante.', style: TextStyle(color: AppColors.gray700)),
      );
    }
    final Set<String> deshacibles = state.deshacibles;
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: AppSizes.spacingSmall),
      itemCount: state.importaciones.length,
      separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.outline),
      itemBuilder: (BuildContext context, int i) {
        final ImportacionCuadranteEntity imp = state.importaciones[i];
        return _FilaImportacion(
          importacion: imp,
          deshacible: deshacibles.contains(imp.id),
          deshaciendo: state.deshaciendoId == imp.id,
          eliminando: state.eliminandoId == imp.id,
          bloqueada: state.ocupado,
        );
      },
    );
  }
}

class _FilaImportacion extends StatelessWidget {
  const _FilaImportacion({
    required this.importacion,
    required this.deshacible,
    required this.deshaciendo,
    required this.eliminando,
    required this.bloqueada,
  });

  final ImportacionCuadranteEntity importacion;
  final bool deshacible;
  final bool deshaciendo;
  final bool eliminando;
  final bool bloqueada;

  @override
  Widget build(BuildContext context) {
    final DateFormat formato = DateFormat('dd/MM/yyyy HH:mm', 'es_ES');
    final ImportacionCuadranteEntity imp = importacion;
    final String origen = <String?>[imp.archivoNombre, imp.hoja].whereType<String>().join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingLarge, vertical: AppSizes.spacingMedium),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      ImportacionFormato.mes(imp.anio, imp.mes),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.gray900),
                    ),
                    const SizedBox(width: AppSizes.spacingSmall),
                    _EstadoBadge(aplicada: imp.aplicada),
                  ],
                ),
                const SizedBox(height: AppSizes.spacingXs),
                Text(
                  '${imp.numPersonas} personas · ${imp.numTurnos} turnos · ${imp.numAusencias} ausencias'
                  '${imp.numTurnosSustituidos > 0 ? ' · ${imp.numTurnosSustituidos} turnos sustituidos' : ''}',
                  style: const TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray700),
                ),
                Text(
                  'Importada el ${formato.format(imp.createdAt.toLocal())}'
                  '${imp.deshechaAt != null ? ' · deshecha el ${formato.format(imp.deshechaAt!.toLocal())}' : ''}'
                  '${origen.isEmpty ? '' : ' · $origen'}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: AppSizes.fontXs, color: AppColors.gray500),
                ),
              ],
            ),
          ),
          if (deshacible)
            AppButton(
              label: 'Deshacer',
              icon: Icons.undo,
              variant: AppButtonVariant.danger,
              size: AppButtonSize.small,
              isLoading: deshaciendo,
              onPressed: bloqueada ? null : () => _confirmarDeshacer(context, imp),
            )
          else if (imp.aplicada)
            const Tooltip(
              message: 'Solo se puede deshacer la última importación de cada mes',
              child: Icon(Icons.lock_outline, color: AppColors.gray400),
            )
          else if (eliminando)
            const SizedBox(
              width: 36,
              height: 36,
              child: Padding(
                padding: EdgeInsets.all(AppSizes.spacingSmall),
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error),
              ),
            )
          else
            AppIconButton(
              icon: Icons.delete_outline,
              tooltip: 'Borrar del historial',
              color: AppColors.error,
              size: 36,
              onPressed: bloqueada ? null : () => _confirmarEliminar(context, imp),
            ),
        ],
      ),
    );
  }
}

class _EstadoBadge extends StatelessWidget {
  const _EstadoBadge({required this.aplicada});

  final bool aplicada;

  @override
  Widget build(BuildContext context) {
    final Color color = aplicada ? AppColors.success : AppColors.gray500;
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Text(
            aplicada ? 'APLICADA' : 'DESHECHA',
            style: TextStyle(fontSize: AppSizes.fontXs, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ),
    );
  }
}

Future<void> _confirmarDeshacer(BuildContext context, ImportacionCuadranteEntity imp) async {
  final HistorialImportacionesCubit cubit = context.read<HistorialImportacionesCubit>();
  final bool? ok = await showConfirmationDialog(
    context: context,
    title: 'Deshacer importación de ${ImportacionFormato.mes(imp.anio, imp.mes)}',
    message: 'Se quitarán del cuadrante los turnos y ausencias que creó esta importación.',
    confirmText: 'Deshacer',
    icon: Icons.undo,
    dobleConfirmacion: false,
    itemDetails: <String, String>{
      'Turnos que se quitan': '${imp.numTurnos}',
      'Ausencias que se quitan': '${imp.numAusencias}',
      'Turnos anteriores que vuelven': '${imp.numTurnosSustituidos}',
    },
    warningMessage:
        'Los cambios hechos a mano después en esos turnos también se perderán. '
        'Si hace falta, puedes volver a importar el mes.',
  );
  if (ok == true) {
    await cubit.deshacer(imp);
  }
}

Future<void> _confirmarEliminar(BuildContext context, ImportacionCuadranteEntity imp) async {
  final HistorialImportacionesCubit cubit = context.read<HistorialImportacionesCubit>();
  final bool? ok = await showSimpleConfirmationDialog(
    context: context,
    title: 'Borrar del historial',
    message:
        '¿Quieres borrar del historial la importación deshecha de ${ImportacionFormato.mes(imp.anio, imp.mes)}?'
        '\n\nEl cuadrante no cambia. Esta acción no se puede deshacer.',
    confirmText: 'Borrar',
    icon: Icons.delete_outline,
  );
  if (ok == true) {
    await cubit.eliminar(imp);
  }
}
