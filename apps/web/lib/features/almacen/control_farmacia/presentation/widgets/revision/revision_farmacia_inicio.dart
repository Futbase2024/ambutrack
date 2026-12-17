import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/utils/selector_archivo.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/cubit/revision_farmacia_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Primer paso de la importación: elegir el PDF o la foto de la hoja de control
class RevisionFarmaciaInicio extends StatelessWidget {
  const RevisionFarmaciaInicio({super.key});

  Future<void> _elegir(BuildContext context) async {
    final RevisionFarmaciaCubit cubit = context.read<RevisionFarmaciaCubit>();
    final SeleccionArchivos? res = await SelectorArchivo.elegir(
      extensiones: <String>['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    final ArchivoElegido? archivo = res?.files.firstOrNull;
    final String? tipo = archivo == null ? null : DocumentoControlFarmacia.mediaTypeDe(archivo.name);
    if (archivo?.bytes != null && tipo != null) {
      await cubit.leerDocumento(
        DocumentoControlFarmacia(mediaType: tipo, bytes: archivo!.bytes!, nombre: archivo.name),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660),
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
                'Elige la hoja de control de caducidades',
                style: TextStyle(fontSize: AppSizes.fontXl, fontWeight: FontWeight.w700, color: AppColors.gray900),
              ),
              const SizedBox(height: AppSizes.spacingMedium),
              const Text(
                'PDF o foto de la hoja "Control caducidad farmacia". La IA lee cada medicamento con sus '
                'caducidades y el total, y lo empareja con el catálogo de productos. Después revisas fila a '
                'fila. No se graba nada hasta que pulses Guardar revisión.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: AppSizes.font, color: AppColors.gray700, height: 1.4),
              ),
              const SizedBox(height: AppSizes.spacingSmall),
              const Text(
                'Al guardar, el stock del almacén de cada producto queda igual a lo contado. Con varias '
                'caducidades, todas las unidades van a la más cercana y el resto de fechas se anotan.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.gray500, height: 1.4),
              ),
              const SizedBox(height: AppSizes.spacingXl),
              AppButton(label: 'Elegir PDF o foto', icon: Icons.folder_open, onPressed: () => _elegir(context)),
            ],
          ),
        ),
      ),
    );
  }
}
