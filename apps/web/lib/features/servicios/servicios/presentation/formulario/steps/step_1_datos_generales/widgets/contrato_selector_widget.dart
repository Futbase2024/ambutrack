import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/contratos/presentation/contrato_etiqueta.dart';
import 'package:flutter/material.dart';

/// Desplegable obligatorio del contrato al que se imputa el servicio.
///
/// Muestra los contratos que cubren la fecha de inicio del servicio (o los
/// activos si aún no hay fecha) y siempre el ya asignado, al editar.
class ContratoSelectorWidget extends StatelessWidget {
  const ContratoSelectorWidget({
    super.key,
    required this.contratoId,
    required this.contratos,
    required this.hospitalesPorId,
    required this.fechaInicio,
    required this.loading,
    required this.onChanged,
  });

  final String? contratoId;
  final List<ContratoEntity> contratos;
  final Map<String, String> hospitalesPorId;
  final DateTime? fechaInicio;
  final bool loading;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final DateTime? fecha = fechaInicio;
    final List<ContratoEntity> disponibles = contratos
        .where(
          (ContratoEntity c) =>
              c.id == contratoId || (fecha != null ? contratoCubreFecha(c, fecha) : c.activo),
        )
        .toList();
    final String hint = loading
        ? 'Cargando contratos…'
        : disponibles.isEmpty
        ? 'No hay contratos vigentes en esa fecha'
        : 'Seleccionar contrato…';
    return GestionFormRow(
      label: 'Contrato',
      required: true,
      child: GestionDropdownField<String>(
        value: contratoId,
        required: true,
        enabled: !loading && disponibles.isNotEmpty,
        hint: hint,
        options: disponibles
            .map((ContratoEntity c) => GestionOption<String>(c.id, contratoEtiqueta(c, hospitalesPorId)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}
