import 'package:ambutrack_web/core/utils/selector_archivo.dart';
import 'package:ambutrack_web/core/widgets/forms/archivo_adjunto_field.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/vehiculos/ficha_tecnica/presentation/widgets/ficha_tecnica_form_data.dart';
import 'package:flutter/material.dart';

/// Sección "Ficha técnica" del formulario de vehículo: documento y datos
/// técnicos de la tarjeta ITV
class FichaTecnicaFormSection extends StatelessWidget {
  const FichaTecnicaFormSection({required this.ficha, required this.onChanged, super.key});

  final FichaTecnicaFormData ficha;
  final VoidCallback onChanged;

  void _set(VoidCallback change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GestionFormSection(title: 'Ficha técnica (tarjeta ITV)'),
        GestionFormRow(
          label: 'Documento',
          child: ArchivoAdjuntoField(
            archivoNuevo: ficha.archivoNuevo,
            urlExistente: ficha.fichaUrl,
            onSeleccionado: (ArchivoElegido a) => _set(() => ficha.archivoNuevo = a),
            onQuitar: () => _set(() {
              ficha.archivoNuevo = null;
              ficha.fichaUrl = null;
            }),
          ),
        ),
        GestionFormColumns(
          children: <Widget>[
            Column(
              children: <Widget>[
                GestionFormRow(
                  label: 'Versión',
                  child: GestionTextField(controller: ficha.version, hint: 'D.2 Tipo/variante'),
                ),
                GestionFormRow(label: 'Color', child: GestionTextField(controller: ficha.color, hint: 'Ej: Amarillo')),
                GestionFormRow(
                  label: 'Combustible',
                  child: GestionTextField(controller: ficha.combustible, hint: 'Ej: Gasóleo'),
                ),
                GestionFormRow(
                  label: 'Emisiones',
                  child: GestionTextField(controller: ficha.emisiones, hint: 'Ej: EURO 6EA'),
                ),
                GestionFormRow(
                  label: 'Neumáticos',
                  child: GestionTextField(controller: ficha.neumaticos, hint: 'Ej: 235/65 R16C'),
                ),
                GestionFormRow(
                  label: 'Homologación',
                  child: GestionTextField(controller: ficha.homologacion, hint: 'K.1 Contraseña'),
                ),
              ],
            ),
            Column(
              children: <Widget>[
                GestionFormRow(label: 'Potencia', child: GestionIntField(controller: ficha.potenciaKw, unit: 'kW')),
                GestionFormRow(label: 'Cilindrada', child: GestionIntField(controller: ficha.cilindrada, unit: 'cm³')),
                GestionFormRow(label: 'MMA', child: GestionIntField(controller: ficha.mma, unit: 'kg')),
                GestionFormRow(label: 'Longitud', child: GestionIntField(controller: ficha.longitud, unit: 'mm')),
                GestionFormRow(label: 'Anchura', child: GestionIntField(controller: ficha.anchura, unit: 'mm')),
                GestionFormRow(label: 'Altura', child: GestionIntField(controller: ficha.altura, unit: 'mm')),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
