import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/formulario/steps/step_1_datos_generales/widgets/observaciones_field_widget.dart';
import 'package:flutter/material.dart';

/// Canales por los que llega una solicitud de servicio (valor en BD → etiqueta)
const Map<String, String> canalesSolicitud = <String, String>{
  'fax': 'Fax',
  'telefono': 'Teléfono',
  'email': 'Email',
  'otro': 'Otro',
};

/// Datos de la solicitud: canal, referencia del solicitante y referencia propia.
///
/// La referencia propia es opcional: si se deja vacía la BD asigna el
/// siguiente correlativo ([proximaReferencia] se muestra como pista).
class SolicitudServicioWidget extends StatelessWidget {
  const SolicitudServicioWidget({
    super.key,
    required this.canal,
    required this.referenciaSolicitante,
    required this.referencia,
    required this.proximaReferencia,
    required this.onCanalChanged,
    required this.onReferenciaSolicitanteChanged,
    required this.onReferenciaChanged,
  });

  final String? canal;
  final String? referenciaSolicitante;
  final String? referencia;
  final String? proximaReferencia;
  final ValueChanged<String?> onCanalChanged;
  final ValueChanged<String?> onReferenciaSolicitanteChanged;
  final ValueChanged<String?> onReferenciaChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GestionFormRow(
          label: 'Canal',
          child: GestionDropdownField<String>(
            value: canal,
            hint: 'Fax, teléfono, email…',
            options: <GestionOption<String>>[
              // '' = sin indicar (permite quitar el canal elegido)
              const GestionOption<String>('', 'Sin indicar'),
              for (final MapEntry<String, String> e in canalesSolicitud.entries) GestionOption<String>(e.key, e.value),
            ],
            onChanged: (String? v) => onCanalChanged(v == null || v.isEmpty ? null : v),
          ),
        ),
        ObservacionesFieldWidget(
          label: 'Ref. solicitante',
          hint: 'Nº de volante, petición…',
          value: referenciaSolicitante,
          onChanged: onReferenciaSolicitanteChanged,
        ),
        ObservacionesFieldWidget(
          label: 'Nuestra referencia',
          hint: proximaReferencia != null ? 'Automática: $proximaReferencia' : 'Automática',
          value: referencia,
          onChanged: onReferenciaChanged,
        ),
      ],
    );
  }
}
