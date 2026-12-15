import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_comunes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_traslado_datos.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Sección de datos del servicio
class DetalleServicioSection extends StatelessWidget {
  const DetalleServicioSection({required this.servicio, super.key});

  final DetalleServicioDatos servicio;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        DetalleDatoItem(
          icono: Icons.medical_services_outlined,
          label: 'Motivo',
          valor: servicio.motivoTraslado.toUpperCase(),
        ),
        const SizedBox(height: 4),
        DetalleDatoItem(icono: Icons.repeat_outlined, label: 'Recurrencia', valor: servicio.tipoRecurrencia),
        const SizedBox(height: 4),
        DetalleDatoItem(
          icono: Icons.local_shipping_outlined,
          label: 'Tipo Ambulancia',
          valor: servicio.tipoAmbulancia.toUpperCase(),
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            Expanded(
              child: DetalleDatoItem(
                icono: Icons.calendar_today_outlined,
                label: 'F. Inicio',
                valor: servicio.fechaInicio,
              ),
            ),
            Expanded(
              child: DetalleDatoItem(icono: Icons.event_outlined, label: 'F. Fin', valor: servicio.fechaFin),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            Expanded(
              child: DetalleDatoItem(icono: Icons.access_time, label: 'H. Recogida', valor: servicio.horaRecogida),
            ),
            if (servicio.requiereVuelta)
              Expanded(
                child: DetalleDatoItem(
                  icono: Icons.access_time_filled,
                  label: 'H. Vuelta',
                  valor: servicio.horaVuelta,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Sección de recursos asignados
class DetalleRecursosSection extends StatelessWidget {
  const DetalleRecursosSection({
    required this.conductor,
    required this.enfermero,
    required this.medico,
    required this.matricula,
    super.key,
  });

  final String conductor;
  final String enfermero;
  final String medico;
  final String matricula;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        DetalleRecursoItem(
          icono: Icons.drive_eta_outlined,
          label: 'Conductor',
          valor: conductor,
          color: AppColors.primary,
        ),
        const SizedBox(height: 6),
        DetalleRecursoItem(
          icono: Icons.directions_car_outlined,
          label: 'Vehículo',
          valor: matricula.toUpperCase(),
          color: AppColors.secondary,
        ),
        const SizedBox(height: 6),
        DetalleRecursoItem(
          icono: Icons.medical_services_outlined,
          label: 'Enfermero',
          valor: enfermero,
          color: AppColors.info,
        ),
        const SizedBox(height: 6),
        DetalleRecursoItem(
          icono: Icons.local_hospital_outlined,
          label: 'Médico',
          valor: medico,
          color: AppColors.formacion,
        ),
      ],
    );
  }
}

/// Sección de requisitos especiales
class DetalleRequisitosSection extends StatelessWidget {
  const DetalleRequisitosSection({required this.servicio, super.key});

  final ServicioEntity servicio;

  @override
  Widget build(BuildContext context) {
    final List<_Requisito> requisitos = <_Requisito>[
      _Requisito('Silla de Ruedas', Icons.accessible, activo: servicio.requiereSillaRuedas),
      _Requisito('Camilla', Icons.airline_seat_flat, activo: servicio.requiereCamilla),
      _Requisito('Requiere Ayuda', Icons.support, activo: servicio.requiereAyuda),
      _Requisito('Acompañante', Icons.group, activo: servicio.requiereAcompanante),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: requisitos.map((_Requisito req) => _RequisitoChip(requisito: req)).toList(),
    );
  }
}

/// Requisito especial del servicio
class _Requisito {
  const _Requisito(this.label, this.icono, {required this.activo});

  final String label;
  final IconData icono;
  final bool activo;
}

/// Chip de un requisito especial (activo/inactivo)
class _RequisitoChip extends StatelessWidget {
  const _RequisitoChip({required this.requisito});

  final _Requisito requisito;

  @override
  Widget build(BuildContext context) {
    final bool activo = requisito.activo;
    final Color colorContenido = activo ? AppColors.success : AppColors.gray400;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: activo ? AppColors.success.withValues(alpha: 0.1) : AppColors.gray100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: activo ? AppColors.success.withValues(alpha: 0.3) : AppColors.gray200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(requisito.icono, size: 12, color: colorContenido),
          const SizedBox(width: 4),
          Text(
            requisito.label,
            style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: colorContenido),
          ),
          const SizedBox(width: 3),
          Icon(activo ? Icons.check_circle : Icons.cancel, size: 10, color: colorContenido),
        ],
      ),
    );
  }
}
