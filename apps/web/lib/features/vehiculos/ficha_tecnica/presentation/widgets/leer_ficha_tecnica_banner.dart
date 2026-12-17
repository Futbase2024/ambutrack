import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/utils/selector_archivo.dart';
import 'package:ambutrack_web/core/utils/storage_subida.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/vehiculos/ficha_tecnica/domain/repositories/ficha_tecnica_repository.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/widgets/form/vehiculo_form_data.dart';
import 'package:flutter/material.dart';

/// Banda superior del formulario de vehículo: lee la tarjeta ITV con IA y
/// rellena el formulario. No guarda nada; el usuario revisa y pulsa Guardar.
class LeerFichaTecnicaBanner extends StatelessWidget {
  const LeerFichaTecnicaBanner({required this.data, required this.onAplicada, super.key});

  final VehiculoFormData data;

  /// Se llama tras rellenar el formulario para reconstruirlo
  final VoidCallback onAplicada;

  /// Nombres de campo de la edge function → etiqueta del formulario
  static const Map<String, String> _etiquetas = <String, String>{
    'matricula': 'Matrícula',
    'numero_bastidor': 'Nº bastidor',
    'marca': 'Marca',
    'modelo': 'Modelo',
    'version': 'Versión',
    'color': 'Color',
    'potencia_kw': 'Potencia',
    'cilindrada_cc': 'Cilindrada',
    'combustible': 'Combustible',
    'nivel_emisiones': 'Emisiones',
    'medida_neumaticos': 'Neumáticos',
    'mma_kg': 'MMA',
    'longitud_mm': 'Longitud',
    'anchura_mm': 'Anchura',
    'altura_mm': 'Altura',
    'plazas_sentado': 'Asientos',
    'plazas_camilla': 'Camillas',
    'contrasena_homologacion': 'Homologación',
    'numero_serie_tarjeta': 'Nº tarjeta ITV',
    'fecha_emision': 'Fecha de emisión',
  };

  Future<void> _leer(BuildContext context) async {
    final SeleccionArchivos? res = await SelectorArchivo.elegir(extensiones: StorageSubida.extensiones);
    final ArchivoElegido? archivo = res?.files.firstOrNull;
    final String? tipo = archivo == null ? null : DocumentoFichaTecnica.mediaTypeDe(archivo.name);
    if (archivo?.bytes == null || tipo == null || !context.mounted) {
      return;
    }
    if (archivo!.size > StorageSubida.maxBytes) {
      await showResultDialog(
        context: context,
        title: 'Archivo demasiado grande',
        message: 'La ficha técnica no debe superar los 10 MB.',
        type: ResultType.warning,
      );
      return;
    }
    unawaited(showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AppLoadingOverlay(
        message: 'Leyendo la ficha técnica...',
        color: AppColors.primary,
        icon: Icons.document_scanner_outlined,
      ),
    ));
    try {
      final LecturaFichaTecnicaEntity lectura = await getIt<FichaTecnicaRepository>().leer(
        DocumentoFichaTecnica(mediaType: tipo, bytes: archivo.bytes!, nombre: archivo.name),
      );
      if (!context.mounted) {
        return;
      }
      Navigator.of(context).pop();
      final List<String> hechos = data.aplicarLectura(lectura, archivo: archivo);
      onAplicada();
      await _mostrarResumen(context, lectura, hechos);
    } on Exception catch (e) {
      debugPrint('❌ LeerFichaTecnicaBanner: $e');
      if (!context.mounted) {
        return;
      }
      Navigator.of(context).pop();
      await showResultDialog(
        context: context,
        title: 'No se pudo leer la ficha',
        message: e.toString(),
        type: ResultType.error,
      );
    }
  }

  Future<void> _mostrarResumen(BuildContext context, LecturaFichaTecnicaEntity l, List<String> hechos) {
    final List<String> dudosos = l.camposDudosos.map((String c) => _etiquetas[c] ?? c).toList();
    final List<String> detalles = <String>[
      if (l.matriculaDeEtiqueta && l.matricula != null)
        'La matrícula se ha leído de la etiqueta del código de barras: confírmala.',
      if (dudosos.isNotEmpty) 'Lectura dudosa: ${dudosos.join(', ')}.',
      ...l.avisos,
    ];
    final bool limpio = detalles.isEmpty;
    return showResultDialog(
      context: context,
      title: hechos.isEmpty ? 'No se ha rellenado nada' : 'Ficha técnica leída',
      message: hechos.isEmpty
          ? 'No se ha reconocido ningún dato. Comprueba que el archivo es la tarjeta ITV.'
          : 'Se han rellenado ${hechos.length} campos: ${hechos.join(', ')}. '
              'Revísalos antes de guardar; la ficha se adjuntará al vehículo.',
      details: limpio ? null : detalles.join('\n'),
      type: hechos.isEmpty ? ResultType.error : (limpio ? ResultType.success : ResultType.warning),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.document_scanner_outlined, color: AppColors.primary, size: 22),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              '¿Tienes la ficha técnica (tarjeta ITV)? Súbela en PDF o foto y la IA rellenará '
              'matrícula, bastidor, marca, modelo, plazas y datos técnicos.',
              style: TextStyle(fontSize: 13, color: AppColors.gray700, height: 1.35),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () => _leer(context),
            icon: const Icon(Icons.auto_awesome, size: 16),
            label: const Text('Leer ficha técnica'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          ),
        ],
      ),
    );
  }
}
