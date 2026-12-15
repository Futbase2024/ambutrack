import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../cubit/its_vehiculo_cubit.dart';
import 'its_certificado_selector.dart';
import 'its_deficiencias_editor.dart';
import 'its_form_campos.dart';

/// Bloque de la inspección: fecha, resultado, renovación y vencimiento (precalculado, editable)
class ItsCamposInspeccion extends StatelessWidget {
  const ItsCamposInspeccion({
    super.key,
    required this.fecha,
    required this.resultado,
    required this.vencimiento,
    required this.intervalo,
    required this.enabled,
    required this.onFecha,
    required this.onResultado,
    required this.onIntervalo,
    required this.onVencimiento,
  });

  final DateTime fecha;
  final ItsResultado resultado;
  final DateTime? vencimiento;
  final TextEditingController intervalo;
  final bool enabled;
  final ValueChanged<DateTime> onFecha;
  final ValueChanged<ItsResultado> onResultado;
  final VoidCallback onIntervalo;
  final ValueChanged<DateTime> onVencimiento;

  @override
  Widget build(BuildContext context) {
    final bool desfavorable = resultado == ItsResultado.desfavorable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ItsCampoFecha(etiqueta: 'Fecha de inspección', fecha: fecha, enabled: enabled, onChanged: onFecha),
        const SizedBox(height: 12),
        ItsResultadoSelector(resultado: resultado, enabled: enabled, onChanged: onResultado),
        const SizedBox(height: 12),
        TextField(
          controller: intervalo,
          enabled: enabled,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => onIntervalo(),
          decoration: const InputDecoration(
            labelText: 'Renovación (meses)',
            helperText: 'Entre 1 y 120',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        ItsCampoFecha(
          etiqueta: 'Vencimiento',
          fecha: desfavorable ? null : vencimiento,
          enabled: enabled && !desfavorable,
          textoVacio: desfavorable ? 'Sin vencimiento (desfavorable)' : 'Lo calcula el sistema',
          ayuda: desfavorable ? null : 'Calculado con la renovación; puedes cambiarlo',
          onChanged: onVencimiento,
        ),
      ],
    );
  }
}

/// Bloque del certificado: entidad, número, deficiencias, observaciones y certificado (foto o PDF)
class ItsCamposCertificado extends StatelessWidget {
  const ItsCamposCertificado({
    super.key,
    required this.entidad,
    required this.numero,
    required this.observaciones,
    required this.deficiencias,
    required this.adjunto,
    required this.tieneGuardado,
    required this.enabled,
    required this.onEntidad,
    required this.onDeficiencias,
    required this.onAdjunto,
  });

  final TextEditingController entidad;
  final TextEditingController numero;
  final TextEditingController observaciones;
  final List<ItsDeficiencia> deficiencias;
  final ItsAdjunto? adjunto;
  final bool tieneGuardado;
  final bool enabled;
  final VoidCallback onEntidad;
  final ValueChanged<List<ItsDeficiencia>> onDeficiencias;
  final ValueChanged<ItsAdjunto?> onAdjunto;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: entidad,
          enabled: enabled,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.next,
          onChanged: (_) => onEntidad(),
          decoration: const InputDecoration(labelText: 'Entidad certificadora *', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: numero,
          enabled: enabled,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Nº de certificado', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        ItsDeficienciasEditor(deficiencias: deficiencias, enabled: enabled, onChanged: onDeficiencias),
        const SizedBox(height: 12),
        TextField(
          controller: observaciones,
          enabled: enabled,
          maxLines: 3,
          minLines: 2,
          textInputAction: TextInputAction.newline,
          decoration: const InputDecoration(labelText: 'Observaciones', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        ItsCertificadoSelector(adjunto: adjunto, tieneGuardado: tieneGuardado, enabled: enabled, onChanged: onAdjunto),
      ],
    );
  }
}
