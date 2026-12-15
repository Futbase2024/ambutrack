import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_comunes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_footer.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_header.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_incidencias.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_paciente_ruta.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_seguimiento.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_servicio_recursos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_traslado_datos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_traslado_format.dart';
import 'package:material_ui/material_ui.dart';

/// Diálogo con los detalles completos del traslado (diseño profesional con secciones)
class TrasladoDetalleDialog extends StatelessWidget {
  const TrasladoDetalleDialog({
    required this.traslado,
    required this.servicio,
    required this.datos,
    this.onEditarServicio,
    super.key,
  });

  final TrasladoEntity traslado;
  final ServicioEntity? servicio;
  final DetalleTrasladoDatos datos;
  final void Function(ServicioEntity servicio)? onEditarServicio;

  /// Muestra el diálogo de detalles del traslado
  static Future<void> show({
    required BuildContext context,
    required TrasladoEntity traslado,
    required ServicioEntity? servicio,
    required Map<String, String> localidadesPorId,
    required Map<String, String> personalPorId,
    required Map<String, String> localidadesPorNombreHospital,
    void Function(ServicioEntity servicio)? onEditarServicio,
  }) {
    final DetalleTrasladoDatos datos = DetalleTrasladoDatos.desde(
      traslado: traslado,
      servicio: servicio,
      localidadesPorId: localidadesPorId,
      personalPorId: personalPorId,
      localidadesPorNombreHospital: localidadesPorNombreHospital,
    );

    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => TrasladoDetalleDialog(
        traslado: traslado,
        servicio: servicio,
        datos: datos,
        onEditarServicio: onEditarServicio,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: SafeArea(
        child: Container(
          width: 780,
          constraints: const BoxConstraints(maxHeight: 600),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: <BoxShadow>[
              BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 12, offset: const Offset(0, 3)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Header principal con estado destacado
              DetalleHeader(datos: datos, codigo: traslado.codigo),
              // Contenido scrolleable con secciones
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: _DetalleSecciones(traslado: traslado, servicio: servicio, datos: datos),
                ),
              ),
              // Footer con botones
              DetalleFooter(
                dialogContext: context,
                traslado: traslado,
                servicio: servicio,
                onEditarServicio: onEditarServicio,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Listado de secciones del cuerpo del diálogo
class _DetalleSecciones extends StatelessWidget {
  const _DetalleSecciones({required this.traslado, required this.servicio, required this.datos});

  final TrasladoEntity traslado;
  final ServicioEntity? servicio;
  final DetalleTrasladoDatos datos;

  @override
  Widget build(BuildContext context) {
    final ServicioEntity? servicioActual = servicio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // SECCIÓN PACIENTE
        DetalleSeccion(
          titulo: 'DATOS DEL PACIENTE',
          icono: Icons.person,
          color: AppColors.primary,
          child: DetallePacienteSection(paciente: datos.paciente),
        ),
        const SizedBox(height: 10),
        // SECCIÓN RUTA (ORIGEN → DESTINO)
        DetalleSeccion(
          titulo: 'RUTA DEL TRASLADO',
          icono: Icons.route,
          color: AppColors.secondary,
          child: DetalleRutaSection(ruta: datos.ruta),
        ),
        const SizedBox(height: 10),
        // SECCIÓN SERVICIO Y RECURSOS (2 columnas)
        _DetalleServicioYRecursos(datos: datos),
        // SECCIÓN REQUISITOS ESPECIALES
        if (servicioActual != null && DetalleTrasladoFormat.tieneRequisitos(servicioActual)) ...<Widget>[
          const SizedBox(height: 10),
          DetalleSeccion(
            titulo: 'REQUISITOS ESPECIALES',
            icono: Icons.accessibility_new,
            color: AppColors.success,
            child: DetalleRequisitosSection(servicio: servicioActual),
          ),
        ],
        const SizedBox(height: 10),
        // SECCIÓN SEGUIMIENTO (TIMELINE)
        DetalleSeccion(
          titulo: 'SEGUIMIENTO DEL TRASLADO',
          icono: Icons.timeline,
          color: AppColors.info,
          child: DetalleTimelineSection(traslado: traslado),
        ),
        // SECCIÓN INCIDENCIAS (registro de lo reportado por el conductor)
        DetalleIncidenciasSection(
          trasladoId: traslado.id,
          permiteRegistrar: !DetalleTrasladoFormat.estaCerrado(traslado.estado),
        ),
        // SECCIÓN OBSERVACIONES
        if (DetalleTrasladoFormat.hayObservaciones(traslado, servicio)) ...<Widget>[
          const SizedBox(height: 10),
          DetalleSeccion(
            titulo: 'OBSERVACIONES',
            icono: Icons.notes,
            color: AppColors.warning,
            child: DetalleObservacionesSection(traslado: traslado, servicio: servicio),
          ),
        ],
        const SizedBox(height: 10),
        // SECCIÓN AUDITORÍA
        DetalleSeccion(
          titulo: 'INFORMACIÓN DE AUDITORÍA',
          icono: Icons.history,
          color: AppColors.gray500,
          child: DetalleAuditoriaSection(traslado: traslado),
        ),
      ],
    );
  }
}

/// Fila con las secciones de servicio y recursos asignados
class _DetalleServicioYRecursos extends StatelessWidget {
  const _DetalleServicioYRecursos({required this.datos});

  final DetalleTrasladoDatos datos;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Servicio
          Expanded(
            child: DetalleSeccion(
              titulo: 'SERVICIO',
              icono: Icons.medical_services,
              color: AppColors.formacion,
              child: DetalleServicioSection(servicio: datos.servicio),
            ),
          ),
          const SizedBox(width: 10),
          // Recursos
          Expanded(
            child: DetalleSeccion(
              titulo: 'RECURSOS ASIGNADOS',
              icono: Icons.groups,
              color: AppColors.warning,
              child: DetalleRecursosSection(
                conductor: datos.conductor,
                enfermero: '-',
                medico: '-',
                matricula: datos.matricula,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
