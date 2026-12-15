import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/administracion/auditoria/presentation/widgets/historial/registro_historial_tab.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/pages/calendario_laboral_page.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/situacion_personal.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/common/personal_gestion_common.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_dias_anuales_tab.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_formacion_tab.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_general_tab.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_gestion_columns.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_lookups.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_preferencias_tab.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_related_tabs.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_situacion_dot.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/personal/personal_situacion_resumen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Ficha lateral del empleado seleccionado
class PersonalDetailPanel extends StatelessWidget {
  const PersonalDetailPanel({
    required this.persona,
    required this.lookups,
    required this.situacion,
    this.onRegistrarAusencia,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  final PersonalEntity? persona;
  final PersonalLookups lookups;

  /// Situación de hoy (disponible, de baja, vacaciones, inactivo…)
  final SituacionPersonal situacion;

  /// Registra una ausencia de la persona; null si no tiene permiso
  final Future<void> Function()? onRegistrarAusencia;

  /// null si el usuario no puede editar (botón oculto)
  final VoidCallback? onEdit;

  /// null si el usuario no puede eliminar (botón oculto)
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final PersonalEntity? p = persona;
    if (p == null) {
      return const GestionDetailEmpty(message: 'Selecciona un empleado para ver su ficha');
    }
    return GestionDetailPanel(
      key: ValueKey<String>(p.id),
      title: p.nombreCompleto,
      badges: <Widget>[
        if (p.categoria?.trim().isNotEmpty ?? false) PersonalCategoriaDot(categoria: p.categoria),
        PersonalServicioDot(servicio: p.categoriaServicio),
        PersonalSituacionDot(situacion: situacion),
      ],
      tabs: <GestionDetailTab>[
        GestionDetailTab(label: 'General', child: PersonalGeneralTab(persona: p, lookups: lookups)),
        GestionDetailTab(
          label: 'Situación',
          child: GestionDetailBody(
            children: <Widget>[
              const GestionDetailSection(title: 'Situación actual'),
              PersonalSituacionResumen(persona: p, onRegistrarAusencia: onRegistrarAusencia),
            ],
          ),
        ),
        GestionDetailTab(
          label: 'Formación',
          child: PersonalFormacionTab(personalId: p.usuarioId ?? p.id),
        ),
        GestionDetailTab(label: 'Equipamiento', child: PersonalEquipamientoTab(personalId: p.id)),
        GestionDetailTab(label: 'Vestuario', child: PersonalVestuarioTab(personalId: p.id)),
        GestionDetailTab(
          label: 'Preferencias',
          child: PersonalPreferenciasTab(personalId: p.id, nombre: p.nombreCompleto),
        ),
        GestionDetailTab(
          label: 'Días anuales',
          child: PersonalDiasAnualesTab(personalId: p.id, nombre: p.nombreCompleto),
        ),
        GestionDetailTab(label: 'Cambios', child: RegistroHistorialTab(tabla: 'tpersonal', registroId: p.id)),
      ],
      primaryAction: _CalendarioButton(personaId: p.id),
      actions: <Widget>[
        if (onEdit != null) GestionDetailEditButton(onPressed: onEdit!),
        if (onDelete != null) GestionDetailDeleteButton(onPressed: onDelete!),
      ],
    );
  }
}

/// Abre el calendario laboral (mes/año) de la persona
class _CalendarioButton extends StatelessWidget {
  const _CalendarioButton({required this.personaId});

  final String personaId;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => context.go(CalendarioLaboralPage.rutaDe(personaId)),
      icon: const Icon(Icons.calendar_month_outlined, size: 16),
      label: const Text('Calendario'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(0, 34),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}
