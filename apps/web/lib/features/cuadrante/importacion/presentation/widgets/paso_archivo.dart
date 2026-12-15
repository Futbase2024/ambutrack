import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/utils/selector_archivo.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_dropdown.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_state.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/importacion_formato.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 1: elegir el Excel, la pestaña y el mes
class PasoArchivo extends StatelessWidget {
  const PasoArchivo({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportacionCuadranteCubit, ImportacionCuadranteState>(
      builder: (BuildContext context, ImportacionCuadranteState state) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.paddingXl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'En Google Sheets: Archivo → Descargar → Microsoft Excel (.xlsx). Después elige aquí el archivo. '
                'Si solo tienes la hoja en papel o una captura, usa "Leer foto con IA" y revisa la vista previa.',
                style: TextStyle(fontSize: AppSizes.font, color: AppColors.gray700),
              ),
              const SizedBox(height: AppSizes.spacingLarge),
              _SelectorExcel(state: state),
              if (state.hojas.isNotEmpty || (state.desdeFoto && state.hoja != null)) ...<Widget>[
                const SizedBox(height: AppSizes.spacingLarge),
                _PestanaYMes(state: state),
              ],
              if (state.hoja != null) ...<Widget>[
                const SizedBox(height: AppSizes.spacingLarge),
                _ResumenHoja(hoja: state.hoja!, desdeFoto: state.desdeFoto),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SelectorExcel extends StatelessWidget {
  const _SelectorExcel({required this.state});

  final ImportacionCuadranteState state;

  Future<void> _elegirFotos(BuildContext context) async {
    final ImportacionCuadranteCubit cubit = context.read<ImportacionCuadranteCubit>();
    final SeleccionArchivos? res = await SelectorArchivo.elegir(
      extensiones: <String>['jpg', 'jpeg', 'png', 'webp'],
      multiple: true,
    );
    final List<ImagenCuadrante> imagenes = <ImagenCuadrante>[
      for (final ArchivoElegido f in res?.files.take(2) ?? const <ArchivoElegido>[])
        if (f.bytes != null && ImagenCuadrante.mediaTypeDe(f.name) != null)
          ImagenCuadrante(mediaType: ImagenCuadrante.mediaTypeDe(f.name)!, bytes: f.bytes!, nombre: f.name),
    ];
    await cubit.leerFotos(imagenes);
  }

  Future<void> _elegir(BuildContext context) async {
    final ImportacionCuadranteCubit cubit = context.read<ImportacionCuadranteCubit>();
    final SeleccionArchivos? res = await SelectorArchivo.elegir(extensiones: <String>['xlsx']);
    final ArchivoElegido? archivo = res?.files.firstOrNull;
    final Uint8List? bytes = archivo?.bytes;
    if (archivo != null && bytes != null) {
      cubit.seleccionarArchivo(archivo.name, bytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        AppButton(
          label: state.archivoNombre == null ? 'Elegir Excel' : 'Cambiar archivo',
          icon: Icons.folder_open,
          variant: state.archivoNombre == null ? AppButtonVariant.primary : AppButtonVariant.outline,
          onPressed: state.datos == null || state.ocupado ? null : () => _elegir(context),
        ),
        const SizedBox(width: AppSizes.spacingSmall),
        AppButton(
          label: 'Leer foto con IA',
          icon: Icons.photo_camera_outlined,
          variant: AppButtonVariant.outline,
          isLoading: state.operacion == OperacionImportacion.leyendoFoto,
          onPressed: state.datos == null || state.ocupado ? null : () => _elegirFotos(context),
        ),
        const SizedBox(width: AppSizes.spacingMedium),
        if (state.operacion == OperacionImportacion.leyendoFoto)
          const Flexible(
            child: Text('Leyendo la foto… puede tardar hasta un minuto.', style: TextStyle(color: AppColors.gray700)),
          )
        else if (state.archivoNombre != null) ...<Widget>[
          Icon(state.desdeFoto ? Icons.image_outlined : Icons.description_outlined, color: AppColors.success),
          const SizedBox(width: AppSizes.spacingXs),
          Flexible(
            child: Text(
              state.archivoNombre!,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.gray900),
            ),
          ),
        ],
      ],
    );
  }
}

class _PestanaYMes extends StatelessWidget {
  const _PestanaYMes({required this.state});

  final ImportacionCuadranteState state;

  @override
  Widget build(BuildContext context) {
    final ImportacionCuadranteCubit cubit = context.read<ImportacionCuadranteCubit>();
    return Row(
      children: <Widget>[
        if (state.hojas.isNotEmpty)
          AppDropdown<String>(
            width: 260,
            label: 'Pestaña',
            value: state.hojaSeleccionada,
            items: <AppDropdownItem<String>>[
              for (final String h in state.hojas) AppDropdownItem<String>(value: h, label: h),
            ],
            onChanged: (String? h) => h == null ? null : cubit.cambiarHoja(h),
          ),
        const SizedBox(width: AppSizes.spacingXl),
        const Text('Mes:', style: TextStyle(color: AppColors.gray700)),
        IconButton(
          tooltip: 'Mes anterior',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => cubit.cambiarMes(-1),
        ),
        SizedBox(
          width: 150,
          child: Text(
            ImportacionFormato.mes(state.anio, state.mes),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: AppSizes.fontMedium, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: 'Mes siguiente',
          icon: const Icon(Icons.chevron_right),
          onPressed: () => cubit.cambiarMes(1),
        ),
        if (state.hoja != null && state.hoja!.mes == null)
          const Text(
            'No se encontró el mes en la hoja: compruébalo.',
            style: TextStyle(fontSize: AppSizes.fontSmall, color: AppColors.warning),
          ),
      ],
    );
  }
}

class _ResumenHoja extends StatelessWidget {
  const _ResumenHoja({required this.hoja, required this.desdeFoto});

  final HojaCuadrante hoja;
  final bool desdeFoto;

  @override
  Widget build(BuildContext context) {
    final bool revisar = desdeFoto && (hoja.totalDudosos > 0 || hoja.avisos.isNotEmpty);
    final String origen = desdeFoto ? 'Foto leída' : 'Pestaña "${hoja.nombreHoja}" leída';
    final String extra = desdeFoto
        ? '\n${hoja.totalDudosos} celdas dudosas (en ámbar en la vista previa): compruébalas con la foto.'
              '${hoja.avisos.map((String a) => '\n• $a').join()}'
        : '';
    return Container(
      padding: const EdgeInsets.all(AppSizes.padding),
      decoration: BoxDecoration(
        color: revisar ? AppColors.warningSoft : AppColors.successSoft,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            revisar ? Icons.warning_amber_rounded : Icons.check_circle_outline,
            color: revisar ? AppColors.warning : AppColors.success,
          ),
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(
            child: Text(
              '$origen: ${hoja.filas.length} personas con turnos y ${hoja.numeroDias} días. '
              'Pulsa Siguiente para emparejar los nombres con las fichas de personal.$extra',
              style: const TextStyle(color: AppColors.gray800),
            ),
          ),
        ],
      ),
    );
  }
}
