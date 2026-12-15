import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_edicion_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/form/its_certificado_picker.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/form/its_deficiencias_editor.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/form/its_form_data.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Campos del formulario de ITS
class ItsFormBody extends StatelessWidget {
  const ItsFormBody({required this.data, required this.onChanged, super.key});

  final ItsFormData data;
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
        const GestionFormSection(title: 'Inspección', first: true),
        _ItsInspeccionCampos(data: data, onSet: _set),
        const GestionFormSection(title: 'Vencimiento'),
        _ItsVencimientoCampos(data: data, onSet: _set),
        const GestionFormSection(title: 'Deficiencias'),
        ItsDeficienciasEditor(deficiencias: data.deficiencias, onChanged: onChanged),
        const GestionFormSection(title: 'Certificado'),
        ItsCertificadoPicker(
          certificado: data.certificado,
          tieneGuardado: data.documentoPath != null,
          onChanged: (ItsCertificadoNuevo? c) => _set(() => data.certificado = c),
        ),
        const GestionFormSection(title: 'Observaciones'),
        GestionTextField(controller: data.observaciones, hint: 'Observaciones de la inspección', maxLines: 3),
      ],
    );
  }
}

class _ItsInspeccionCampos extends StatelessWidget {
  const _ItsInspeccionCampos({required this.data, required this.onSet});

  final ItsFormData data;
  final ValueChanged<VoidCallback> onSet;

  @override
  Widget build(BuildContext context) {
    return GestionFormColumns(
      children: <Widget>[
        Column(
          children: <Widget>[
            GestionFormRow(
              label: 'Fecha inspección',
              required: true,
              child: GestionDateField(
                value: data.fechaInspeccion,
                required: true,
                lastDate: DateTime.now().add(const Duration(days: 1)),
                onChanged: (DateTime? v) => onSet(() {
                  data.fechaInspeccion = v ?? data.fechaInspeccion;
                  data.recalcularVencimiento();
                }),
              ),
            ),
            GestionFormRow(
              label: 'Resultado',
              required: true,
              child: GestionDropdownField<ItsResultado>(
                value: data.resultado,
                required: true,
                options: ItsFormOptions.resultados,
                onChanged: (ItsResultado? v) => onSet(() {
                  data.resultado = v ?? data.resultado;
                  data.recalcularVencimiento();
                }),
              ),
            ),
          ],
        ),
        Column(
          children: <Widget>[
            GestionFormRow(
              label: 'Entidad',
              required: true,
              child: GestionTextField(
                controller: data.entidad,
                hint: 'Entidad certificadora',
                validator: GestionFormStyle.requerido,
              ),
            ),
            GestionFormRow(
              label: 'Nº certificado',
              child: GestionTextField(controller: data.numero, hint: 'Número de certificado'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ItsVencimientoCampos extends StatelessWidget {
  const _ItsVencimientoCampos({required this.data, required this.onSet});

  final ItsFormData data;
  final ValueChanged<VoidCallback> onSet;

  static String? _validarIntervalo(String? v) {
    final int? n = int.tryParse((v ?? '').trim());
    return n == null || n < 1 || n > 120 ? 'Entre 1 y 120 meses' : null;
  }

  @override
  Widget build(BuildContext context) {
    return GestionFormColumns(
      children: <Widget>[
        GestionFormRow(
          label: 'Intervalo',
          required: true,
          child: GestionTextField(
            controller: data.intervalo,
            hint: '24',
            suffixText: 'meses',
            textAlign: TextAlign.end,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
            validator: _validarIntervalo,
            onChanged: (String _) => onSet(data.recalcularVencimiento),
          ),
        ),
        GestionFormRow(
          label: 'Vencimiento',
          required: !data.esDesfavorable,
          child: data.esDesfavorable
              ? const GestionFormReadOnly(value: 'Sin vencimiento (resultado desfavorable)')
              : GestionDateField(
                  // La clave cambia con la fecha calculada para que el campo la refleje
                  key: ValueKey<DateTime?>(data.fechaVencimiento),
                  value: data.fechaVencimiento,
                  required: true,
                  onChanged: (DateTime? v) => onSet(() {
                    data
                      ..fechaVencimiento = v
                      ..vencimientoManual = v != null;
                  }),
                ),
        ),
      ],
    );
  }
}
