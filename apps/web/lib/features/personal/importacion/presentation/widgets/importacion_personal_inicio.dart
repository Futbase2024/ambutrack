import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/utils/selector_archivo.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/cubit/importacion_personal_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Primer paso: elegir el PDF o la foto del listado
class ImportacionPersonalInicio extends StatelessWidget {
  const ImportacionPersonalInicio({super.key});

  Future<void> _elegir(BuildContext context) async {
    final ImportacionPersonalCubit cubit = context.read<ImportacionPersonalCubit>();
    final SeleccionArchivos? res = await SelectorArchivo.elegir(
      extensiones: <String>['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    final ArchivoElegido? archivo = res?.files.firstOrNull;
    final String? tipo = archivo == null ? null : DocumentoListadoPersonal.mediaTypeDe(archivo.name);
    if (archivo?.bytes != null && tipo != null) {
      await cubit.leerDocumento(
        DocumentoListadoPersonal(mediaType: tipo, bytes: archivo!.bytes!, nombre: archivo.name),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final int existentes = context.select((ImportacionPersonalCubit c) => c.state.existentes?.length ?? 0);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.paddingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(AppSizes.padding),
                decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                child: const Icon(Icons.document_scanner_outlined, size: 48, color: AppColors.primary),
              ),
              const SizedBox(height: AppSizes.spacingLarge),
              const Text(
                'Elige el listado de personal',
                style: TextStyle(fontSize: AppSizes.fontXl, fontWeight: FontWeight.w700, color: AppColors.gray900),
              ),
              const SizedBox(height: AppSizes.spacingMedium),
              const Text(
                'PDF del programa de nóminas ("Listado personal") o una foto/captura. La IA lee cada fila y separa '
                'nombre y apellidos. Después verás a cada trabajador comparado con las fichas que ya tienes y '
                'eliges a quién importar. No se graba nada hasta que pulses Importar.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: AppSizes.font, color: AppColors.gray700, height: 1.4),
              ),
              const SizedBox(height: AppSizes.spacingSmall),
              Text(
                'Ahora hay $existentes fichas de personal en la empresa.',
                style: const TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray500),
              ),
              const SizedBox(height: AppSizes.spacingXl),
              AppButton(
                label: 'Elegir PDF o foto',
                icon: Icons.folder_open,
                onPressed: () => _elegir(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
