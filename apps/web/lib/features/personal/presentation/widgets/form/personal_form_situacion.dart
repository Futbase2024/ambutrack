import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/personal/domain/entities/motivo_baja_empresa.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/form/personal_form_data.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_registrar_ausencia.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_situacion_resumen.dart';
import 'package:material_ui/material_ui.dart';

/// Sección "Situación laboral" del formulario de Personal.
///
/// Activo/inactivo = trabaja o no en la empresa (con fecha y motivo de salida).
/// Las bajas temporales (médica, vacaciones…) se registran como ausencias:
/// al editar se muestra el resumen con el botón "Registrar ausencia".
class PersonalFormSituacion extends StatelessWidget {
  const PersonalFormSituacion({required this.data, required this.onChanged, this.persona, super.key});

  final PersonalFormData data;

  /// Ficha que se edita (null al crear)
  final PersonalEntity? persona;

  /// Notifica cambios para que el diálogo se reconstruya
  final VoidCallback onChanged;

  void _set(VoidCallback change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final PersonalEntity? p = persona;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GestionFormSection(title: 'Situación laboral'),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Estado',
              child: GestionSwitchField(
                value: data.activo,
                text: data.activo ? 'Trabaja en la empresa' : 'Ya no trabaja en la empresa',
                enabled: p != null,
                onChanged: (bool v) => _set(() => data.cambiarActivo(valor: v)),
              ),
            ),
            GestionFormRow(
              label: 'Fin contrato',
              child: GestionDateField(
                value: data.fechaFinContrato,
                firstDate: DateTime(2000),
                onChanged: (DateTime? v) => _set(() => data.fechaFinContrato = v),
              ),
            ),
          ],
        ),
        const _NotaAusencias(),
        if (!data.activo) _BajaEmpresaCampos(data: data, onChanged: onChanged),
        if (data.estadoCambiado && data.tieneAcceso) _AvisoAcceso(activo: data.activo),
        if (p != null) ...<Widget>[
          const GestionFormSection(title: 'Situación actual'),
          PersonalSituacionResumen(persona: p, onRegistrarAusencia: () => registrarAusenciaPara(context, p)),
        ],
      ],
    );
  }
}

/// Fecha y motivo de salida de la empresa (obligatorios si ya no trabaja en ella)
class _BajaEmpresaCampos extends StatelessWidget {
  const _BajaEmpresaCampos({required this.data, required this.onChanged});

  final PersonalFormData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return GestionFormColumns(
      children: <Widget>[
        GestionFormRow(
          label: 'Fecha salida',
          required: true,
          child: GestionDateField(
            value: data.fechaBajaEmpresa,
            required: true,
            firstDate: DateTime(1950),
            onChanged: (DateTime? v) {
              data.fechaBajaEmpresa = v;
              onChanged();
            },
          ),
        ),
        GestionFormRow(
          label: 'Motivo salida',
          required: true,
          child: GestionDropdownField<MotivoBajaEmpresa>(
            value: data.motivoBajaEmpresa,
            required: true,
            hint: 'Seleccionar motivo',
            options: MotivoBajaEmpresa.values
                .map((MotivoBajaEmpresa m) => GestionOption<MotivoBajaEmpresa>(m, m.label))
                .toList(),
            onChanged: (MotivoBajaEmpresa? v) {
              data.motivoBajaEmpresa = v;
              onChanged();
            },
          ),
        ),
      ],
    );
  }
}

/// Recordatorio: las bajas médicas y vacaciones no se ponen aquí
class _NotaAusencias extends StatelessWidget {
  const _NotaAusencias();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Icon(Icons.info_outline, size: 16, color: AppColors.info),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              '¿Baja médica, vacaciones o un permiso? No quites "Trabaja en la empresa": '
              'usa «Registrar ausencia» en Situación actual.',
              style: TextStyle(fontSize: 12.5, color: AppColors.gray600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso de lo que pasará con la cuenta de acceso al guardar
class _AvisoAcceso extends StatelessWidget {
  const _AvisoAcceso({required this.activo});

  final bool activo;

  @override
  Widget build(BuildContext context) {
    final Color color = activo ? AppColors.success : AppColors.warning;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: <Widget>[
          Icon(activo ? Icons.lock_open_outlined : Icons.lock_outline, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              activo
                  ? 'Al guardar se reactivará su acceso a la app.'
                  : 'Al guardar se bloqueará su acceso a la app. Los turnos ya asignados no se borran.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.gray700),
            ),
          ),
        ],
      ),
    );
  }
}
