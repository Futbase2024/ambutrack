import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_comunes.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Sección de timeline/seguimiento del traslado
class DetalleTimelineSection extends StatelessWidget {
  const DetalleTimelineSection({required this.traslado, super.key});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final List<_PasoTimeline> pasos = <_PasoTimeline>[
      _PasoTimeline('Enviado', traslado.fechaEnviado, Icons.send),
      _PasoTimeline('Recibido', traslado.fechaRecibidoConductor, Icons.check_circle),
      _PasoTimeline('En Origen', traslado.fechaEnOrigen, Icons.location_on),
      _PasoTimeline('En Tránsito', traslado.fechaSaliendoOrigen, Icons.directions_car),
      _PasoTimeline('En Destino', traslado.fechaEnDestino, Icons.flag),
      _PasoTimeline('Finalizado', traslado.fechaFinalizado, Icons.done_all),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: pasos.asMap().entries.map((MapEntry<int, _PasoTimeline> entry) {
        return Expanded(
          child: _PasoTimelineItem(paso: entry.value, esUltimo: entry.key == pasos.length - 1),
        );
      }).toList(),
    );
  }
}

/// Paso del timeline de seguimiento
class _PasoTimeline {
  const _PasoTimeline(this.label, this.fecha, this.icono);

  final String label;
  final DateTime? fecha;
  final IconData icono;
}

/// Item visual de un paso del timeline (círculo + textos + conector)
class _PasoTimelineItem extends StatelessWidget {
  const _PasoTimelineItem({required this.paso, required this.esUltimo});

  final _PasoTimeline paso;
  final bool esUltimo;

  @override
  Widget build(BuildContext context) {
    final DateTime? fecha = paso.fecha;
    final bool completado = fecha != null;

    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            children: <Widget>[
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: completado ? AppColors.success : AppColors.gray100,
                  shape: BoxShape.circle,
                  border: Border.all(color: completado ? AppColors.success : AppColors.gray200, width: 1.5),
                ),
                child: Icon(paso.icono, size: 11, color: completado ? Colors.white : AppColors.gray400),
              ),
              const SizedBox(height: 4),
              Text(
                paso.label,
                style: GoogleFonts.inter(
                  fontSize: 7,
                  fontWeight: completado ? FontWeight.w600 : FontWeight.normal,
                  color: completado ? AppColors.textPrimaryLight : AppColors.textSecondaryLight,
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                completado ? DateFormat('HH:mm').format(fecha) : '--:--',
                style: GoogleFonts.inter(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  color: completado ? AppColors.success : AppColors.gray400,
                ),
              ),
              if (completado)
                Text(
                  DateFormat('dd/MM').format(fecha),
                  style: GoogleFonts.inter(fontSize: 7, color: AppColors.textSecondaryLight),
                ),
            ],
          ),
        ),
        if (!esUltimo)
          Container(
            width: 10,
            height: 1.5,
            margin: const EdgeInsets.only(bottom: 18),
            color: completado ? AppColors.success : AppColors.gray200,
          ),
      ],
    );
  }
}

/// Sección de observaciones (traslado y servicio)
class DetalleObservacionesSection extends StatelessWidget {
  const DetalleObservacionesSection({required this.traslado, required this.servicio, super.key});

  final TrasladoEntity traslado;
  final ServicioEntity? servicio;

  @override
  Widget build(BuildContext context) {
    final String? obsTraslado = traslado.observaciones;
    final String? obsMedTraslado = traslado.observacionesMedicas;
    final String? obsServicio = servicio?.observaciones;
    final String? obsMedServicio = servicio?.observacionesMedicas;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (obsTraslado != null && obsTraslado.isNotEmpty) ...<Widget>[
          DetalleObservacionItem(
            titulo: 'Observaciones del Traslado',
            texto: obsTraslado,
            icono: Icons.note_outlined,
            color: AppColors.info,
          ),
          const SizedBox(height: 6),
        ],
        if (obsMedTraslado != null && obsMedTraslado.isNotEmpty) ...<Widget>[
          DetalleObservacionItem(
            titulo: 'Observaciones Médicas',
            texto: obsMedTraslado,
            icono: Icons.medical_information_outlined,
            color: AppColors.warning,
          ),
          const SizedBox(height: 6),
        ],
        if (obsServicio != null && obsServicio.isNotEmpty) ...<Widget>[
          DetalleObservacionItem(
            titulo: 'Observaciones del Servicio',
            texto: obsServicio,
            icono: Icons.assignment_outlined,
            color: AppColors.secondary,
          ),
          const SizedBox(height: 6),
        ],
        if (obsMedServicio != null && obsMedServicio.isNotEmpty)
          DetalleObservacionItem(
            titulo: 'Observaciones Médicas',
            texto: obsMedServicio,
            icono: Icons.medical_information,
            color: AppColors.error,
          ),
      ],
    );
  }
}

/// Sección de información de auditoría
class DetalleAuditoriaSection extends StatelessWidget {
  const DetalleAuditoriaSection({required this.traslado, super.key});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final DateFormat formato = DateFormat('dd/MM/yyyy HH:mm');
    final String createdAt = traslado.createdAt != null ? formato.format(traslado.createdAt!) : '-';
    final String updatedAt = traslado.updatedAt != null ? formato.format(traslado.updatedAt!) : '-';
    final String fechaAsignacion =
        traslado.fechaAsignacion != null ? formato.format(traslado.fechaAsignacion!) : '-';

    return Row(
      children: <Widget>[
        Expanded(child: DetalleDatoItem(icono: Icons.add_circle_outline, label: 'Creado', valor: createdAt)),
        Expanded(child: DetalleDatoItem(icono: Icons.edit_outlined, label: 'Actualizado', valor: updatedAt)),
        Expanded(
          child: DetalleDatoItem(
            icono: Icons.assignment_ind_outlined,
            label: 'Asignado',
            valor: fechaAsignacion,
          ),
        ),
      ],
    );
  }
}
