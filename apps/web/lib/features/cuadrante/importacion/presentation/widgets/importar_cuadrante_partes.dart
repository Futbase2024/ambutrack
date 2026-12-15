import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_state.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/importar_cuadrante_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Título del asistente con los pasos y el botón de cerrar
class ImportacionCabecera extends StatelessWidget {
  const ImportacionCabecera({super.key});

  @override
  Widget build(BuildContext context) {
    final PasoImportacion paso = context.select((ImportacionCuadranteCubit c) => c.state.paso);
    final bool ocupado = context.select((ImportacionCuadranteCubit c) => c.state.ocupado);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingLarge, AppSizes.padding, AppSizes.padding, AppSizes.padding),
      child: Row(
        children: <Widget>[
          const Icon(Icons.upload_file, color: AppColors.primary),
          const SizedBox(width: AppSizes.spacingSmall),
          const Text(
            'Importar cuadrante desde Excel',
            style: TextStyle(fontSize: AppSizes.fontLarge, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
          const Spacer(),
          for (final PasoImportacion p in PasoImportacion.values) _PasoChip(paso: p, actual: paso),
          const SizedBox(width: AppSizes.spacingMedium),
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

class _PasoChip extends StatelessWidget {
  const _PasoChip({required this.paso, required this.actual});

  final PasoImportacion paso;
  final PasoImportacion actual;

  @override
  Widget build(BuildContext context) {
    final bool activo = paso == actual;
    final bool hecho = paso.index < actual.index;
    final Color color = activo ? AppColors.primary : (hecho ? AppColors.success : AppColors.gray400);
    return Padding(
      padding: const EdgeInsets.only(left: AppSizes.spacingSmall),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          CircleAvatar(
            radius: 11,
            backgroundColor: color,
            child: hecho
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : Text(
                    '${paso.index + 1}',
                    style: const TextStyle(fontSize: AppSizes.fontXs, color: Colors.white),
                  ),
          ),
          const SizedBox(width: AppSizes.spacingXs),
          Text(
            paso.titulo,
            style: TextStyle(
              fontSize: AppSizes.fontSmall,
              fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
              color: activo ? AppColors.gray900 : AppColors.gray600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Botones Atrás / Siguiente / Importar
class ImportacionPie extends StatelessWidget {
  const ImportacionPie({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportacionCuadranteCubit, ImportacionCuadranteState>(
      builder: (BuildContext context, ImportacionCuadranteState state) {
        final ImportacionCuadranteCubit cubit = context.read<ImportacionCuadranteCubit>();
        final bool ultimo = state.paso == PasoImportacion.vistaPrevia;
        return Padding(
          padding: const EdgeInsets.all(AppSizes.padding),
          child: Row(
            children: <Widget>[
              Expanded(child: _Aviso(state: state)),
              if (state.paso != PasoImportacion.archivo)
                AppButton(
                  label: 'Atrás',
                  icon: Icons.arrow_back,
                  variant: AppButtonVariant.outline,
                  onPressed: state.ocupado ? null : () => cubit.irAPaso(PasoImportacion.values[state.paso.index - 1]),
                ),
              const SizedBox(width: AppSizes.spacingMedium),
              AppButton(
                label: ultimo ? 'Importar' : 'Siguiente',
                icon: ultimo ? Icons.upload_file : Icons.arrow_forward,
                isLoading: state.operacion == OperacionImportacion.importando,
                onPressed: !state.puedeAvanzar
                    ? null
                    : ultimo
                    ? () => confirmarImportacion(context)
                    : () => cubit.irAPaso(PasoImportacion.values[state.paso.index + 1]),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Motivo por el que no se puede avanzar
class _Aviso extends StatelessWidget {
  const _Aviso({required this.state});

  final ImportacionCuadranteState state;

  String? get _texto {
    if (state.paso == PasoImportacion.personas && state.personasRepetidas.isNotEmpty) {
      return 'Hay personas elegidas en más de una fila.';
    }
    if (state.paso == PasoImportacion.personas && state.seleccion.isEmpty) {
      return 'Empareja al menos una persona.';
    }
    if (state.paso == PasoImportacion.vistaPrevia && (state.propuesta?.tieneDesconocidas ?? false)) {
      return 'Asigna los códigos desconocidos antes de importar.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final String? texto = _texto;
    if (texto == null) {
      return const SizedBox.shrink();
    }
    return Row(
      children: <Widget>[
        const Icon(Icons.info_outline, size: AppSizes.iconSmall, color: AppColors.warning),
        const SizedBox(width: AppSizes.spacingXs),
        Flexible(
          child: Text(
            texto,
            style: const TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray700),
          ),
        ),
      ],
    );
  }
}
