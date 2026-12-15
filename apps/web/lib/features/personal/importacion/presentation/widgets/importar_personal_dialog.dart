import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/cubit/importacion_personal_cubit.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/cubit/importacion_personal_state.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/widgets/importacion_personal_inicio.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/widgets/importacion_personal_revision.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Abre la pantalla "Importar personal". Devuelve true si se grabó algo.
Future<bool?> mostrarImportarPersonalDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<ImportacionPersonalCubit>(
      create: (BuildContext _) => getIt<ImportacionPersonalCubit>()..iniciar(),
      child: const ImportarPersonalDialog(),
    ),
  );
}

/// Importación de personal desde el listado del programa de nóminas
class ImportarPersonalDialog extends StatelessWidget {
  const ImportarPersonalDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<ImportacionPersonalCubit, ImportacionPersonalState>(
      listenWhen: (ImportacionPersonalState a, ImportacionPersonalState b) =>
          (b.error != null && a.error != b.error) || a.operacion != b.operacion,
      listener: _escuchar,
      child: Dialog(
        insetPadding: const EdgeInsets.all(AppSizes.paddingLarge),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400, maxHeight: 860),
            child: const Column(
              children: <Widget>[
                _Cabecera(),
                Divider(height: 1, color: AppColors.outline),
                Expanded(child: _Cuerpo()),
                Divider(height: 1, color: AppColors.outline),
                _Pie(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _escuchar(BuildContext context, ImportacionPersonalState state) async {
    final String? error = state.error;
    if (error != null) {
      await showResultDialog(context: context, title: 'No se pudo completar', message: error, type: ResultType.error);
      return;
    }
    final ResultadoImportacionPersonal? r = state.resultado;
    if (state.operacion != OperacionImportacionPersonal.importada || r == null) {
      return;
    }
    final String omitidos = r.omitidos
        .map((OmitidoImportacionPersonal o) => '• ${o.nombre}: ${o.motivo}')
        .join('\n');
    await showResultDialog(
      context: context,
      title: 'Personal importado',
      message: '${r.creados} fichas nuevas y ${r.completados} fichas completadas.'
          '${r.sinPoblacion > 0 ? '\n${r.sinPoblacion} con población que no está en el catálogo '
              '(quedan sin población).' : ''}'
          '${r.omitidos.isNotEmpty ? '\n${r.omitidos.length} no se grabaron.' : ''}',
      details: omitidos.isEmpty ? null : omitidos,
      type: r.omitidos.isEmpty ? ResultType.success : ResultType.warning,
    );
    if (context.mounted) {
      Navigator.of(context).pop(true);
    }
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    final bool ocupado = context.select((ImportacionPersonalCubit c) => c.state.ocupado);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingLarge, AppSizes.padding, AppSizes.padding, AppSizes.padding),
      child: Row(
        children: <Widget>[
          const Icon(Icons.group_add_outlined, color: AppColors.primary),
          const SizedBox(width: AppSizes.spacingSmall),
          const Text(
            'Importar personal',
            style: TextStyle(fontSize: AppSizes.fontLarge, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Cerrar',
            icon: const Icon(Icons.close),
            onPressed: ocupado ? null : () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportacionPersonalCubit, ImportacionPersonalState>(
      buildWhen: (ImportacionPersonalState a, ImportacionPersonalState b) =>
          a.operacion != b.operacion || a.filas.isEmpty != b.filas.isEmpty,
      builder: (BuildContext context, ImportacionPersonalState state) {
        return switch (state.operacion) {
          OperacionImportacionPersonal.cargando =>
            const AppLoadingIndicator(message: 'Cargando el personal de la empresa...'),
          OperacionImportacionPersonal.leyendo => const AppLoadingIndicator(
              message: 'Leyendo el listado con IA... puede tardar uno o dos minutos.',
              icon: Icons.document_scanner_outlined,
            ),
          OperacionImportacionPersonal.importando =>
            const AppLoadingIndicator(message: 'Importando personal...', icon: Icons.add_circle_outline),
          _ when state.filas.isEmpty => const ImportacionPersonalInicio(),
          _ => const ImportacionPersonalRevision(),
        };
      },
    );
  }
}

class _Pie extends StatelessWidget {
  const _Pie();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportacionPersonalCubit, ImportacionPersonalState>(
      builder: (BuildContext context, ImportacionPersonalState state) {
        final int crear = state.marcadasCrear;
        final int completar = state.marcadasCompletar;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingLarge, vertical: AppSizes.padding),
          child: Row(
            children: <Widget>[
              if (state.filas.isNotEmpty)
                Expanded(
                  child: Text(
                    'Marcadas: $crear nuevas y $completar para completar datos.',
                    style: const TextStyle(color: AppColors.gray700),
                  ),
                )
              else
                const Spacer(),
              AppButton(
                label: 'Cancelar',
                variant: AppButtonVariant.outline,
                onPressed: state.ocupado ? null : () => Navigator.of(context).pop(false),
              ),
              const SizedBox(width: AppSizes.spacingSmall),
              AppButton(
                label: 'Importar ${crear + completar > 0 ? '(${crear + completar})' : ''}',
                icon: Icons.add,
                isLoading: state.operacion == OperacionImportacionPersonal.importando,
                onPressed: state.ocupado || crear + completar == 0 ? null : () => _confirmar(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmar(BuildContext context) async {
    final ImportacionPersonalCubit cubit = context.read<ImportacionPersonalCubit>();
    final ImportacionPersonalState state = cubit.state;
    final bool? ok = await showConfirmationDialog(
      context: context,
      title: 'Importar personal',
      message: 'Se crearán las fichas nuevas marcadas. En las fichas que ya existen solo se rellenarán '
          'los datos que estén vacíos; no se cambia nada de lo que ya tienen.',
      confirmText: 'Importar',
      icon: Icons.group_add_outlined,
      iconColor: AppColors.primary,
      confirmButtonColor: AppColors.primary,
      dobleConfirmacion: false,
      itemDetails: <String, String>{
        'Fichas nuevas': '${state.marcadasCrear}',
        'Fichas a completar': '${state.marcadasCompletar}',
        'Sin marcar': '${state.filas.length - state.seleccion.length}',
      },
    );
    if (ok == true) {
      await cubit.importar();
    }
  }
}
