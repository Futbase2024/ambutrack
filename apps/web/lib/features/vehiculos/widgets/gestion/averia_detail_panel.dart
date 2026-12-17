import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/administracion/auditoria/presentation/widgets/historial/registro_historial_tab.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/averia_fotos.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/averia_gestion_columns.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/averia_ordenes_tab.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:flutter/material.dart';

/// Ficha lateral de la avería seleccionada
class AveriaDetailPanel extends StatelessWidget {
  const AveriaDetailPanel({
    required this.incidencia,
    required this.vehiculos,
    required this.onAsignar,
    required this.onEdit,
    required this.onDelete,
    required this.onCrearOrden,
    required this.onReenviarAviso,
    required this.urlFoto,
    this.mecanicos = const <String, String>{},
    this.ordenesRefresh = 0,
    super.key,
  });

  final IncidenciaVehiculoEntity? incidencia;
  final Map<String, VehiculoEntity> vehiculos;

  /// Nombre de cada mecánico por ID
  final Map<String, String> mecanicos;

  /// Asigna la avería a un mecánico
  final VoidCallback onAsignar;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// Crea una orden de reparación a partir de la avería
  final VoidCallback onCrearOrden;

  /// Vuelve a avisar (notificación + push) a los gestores de flota
  final VoidCallback onReenviarAviso;

  /// URL firmada de una foto adjunta (bucket privado)
  final AveriaUrlFoto urlFoto;

  /// Cambia para recargar la pestaña de órdenes vinculadas
  final int ordenesRefresh;

  static bool _admiteOrden(EstadoIncidencia e) => e != EstadoIncidencia.resuelta && e != EstadoIncidencia.cerrada;

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity? i = incidencia;
    if (i == null) {
      return const GestionDetailEmpty(message: 'Selecciona una avería para ver su ficha');
    }
    return GestionDetailPanel(
      key: ValueKey<String>(i.id),
      title: i.titulo,
      badges: <Widget>[
        GestionDotLabel(label: i.estado.nombre, color: averiaEstadoColor(i.estado)),
        GestionDotLabel(
          label: 'Prioridad ${i.prioridad.nombre.toLowerCase()}',
          color: averiaPrioridadColor(i.prioridad),
        ),
      ],
      tabs: <GestionDetailTab>[
        GestionDetailTab(
          label: 'General',
          child: _AveriaGeneralTab(
            incidencia: i,
            vehiculo: vehiculos[i.vehiculoId],
            asignado: averiaAsignado(i, mecanicos),
            urlFoto: urlFoto,
          ),
        ),
        GestionDetailTab(
          label: 'Resolución',
          child: _AveriaResolucionTab(incidencia: i, asignado: averiaAsignado(i, mecanicos)),
        ),
        GestionDetailTab(
          label: 'Taller',
          child: AveriaOrdenesTab(averia: i, refreshToken: ordenesRefresh),
        ),
        GestionDetailTab(
          label: 'Cambios',
          child: RegistroHistorialTab(tabla: 'incidencias_vehiculos', registroId: i.id),
        ),
      ],
      actions: <Widget>[
        if (_admiteOrden(i.estado))
          FlotaPanelButton(
            icon: Icons.engineering_outlined,
            label: i.asignadoA == null ? 'Asignar' : 'Reasignar',
            onPressed: onAsignar,
          ),
        if (_admiteOrden(i.estado))
          FlotaPanelButton(
            icon: Icons.build_outlined,
            label: 'Crear orden',
            color: AppColors.secondary,
            onPressed: onCrearOrden,
          ),
        FlotaPanelButton(
          icon: Icons.notifications_active_outlined,
          label: 'Avisar',
          color: AppColors.warning,
          onPressed: onReenviarAviso,
        ),
        FlotaPanelButton.edit(onPressed: onEdit),
        FlotaPanelButton.delete(onPressed: onDelete),
      ],
    );
  }
}

class _AveriaGeneralTab extends StatelessWidget {
  const _AveriaGeneralTab({
    required this.incidencia,
    required this.vehiculo,
    required this.asignado,
    required this.urlFoto,
  });

  final IncidenciaVehiculoEntity incidencia;
  final VehiculoEntity? vehiculo;
  final String asignado;
  final AveriaUrlFoto urlFoto;

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity i = incidencia;
    final VehiculoEntity? v = vehiculo;
    return GestionDetailBody(
      children: <Widget>[
        const GestionDetailSection(title: 'Incidencia'),
        GestionDetailField(label: 'Tipo', value: i.tipo.nombre),
        GestionDetailField(
          label: 'Prioridad',
          child: GestionDotLabel(label: i.prioridad.nombre, color: averiaPrioridadColor(i.prioridad)),
        ),
        GestionDetailField(
          label: 'Estado',
          child: GestionDotLabel(label: i.estado.nombre, color: averiaEstadoColor(i.estado)),
        ),
        GestionDetailField(label: 'Fecha reporte', value: GestionFormatters.fecha(i.fechaReporte)),
        GestionDetailField(label: 'Reportado por', value: i.reportadoPorNombre),
        GestionDetailField(label: 'Mecánico', value: asignado.isEmpty ? 'Sin asignar' : asignado),
        const GestionDetailSection(title: 'Vehículo'),
        GestionDetailField(label: 'Matrícula', value: v?.matricula ?? i.vehiculoId),
        GestionDetailField(label: 'Marca/Modelo', value: v == null ? null : '${v.marca} ${v.modelo}'),
        GestionDetailField(
          label: 'Km reporte',
          value: i.kilometrajeReporte == null ? null : flotaKm(i.kilometrajeReporte),
        ),
        GestionDetailField(label: 'Ubicación', value: i.ubicacionReporte),
        const GestionDetailSection(title: 'Descripción'),
        FlotaNotes(i.descripcion),
        GestionDetailSection(title: 'Fotos (${i.fotosUrls?.length ?? 0})'),
        AveriaFotos(rutas: i.fotosUrls ?? const <String>[], urlFoto: urlFoto, titulo: v?.matricula ?? i.titulo),
        const GestionDetailSection(title: 'Registro'),
        GestionDetailField(label: 'Alta', value: GestionFormatters.fecha(i.createdAt)),
        GestionDetailField(
          label: 'Modificado',
          value: i.updatedAt == null ? null : GestionFormatters.fecha(i.updatedAt),
        ),
      ],
    );
  }
}

class _AveriaResolucionTab extends StatelessWidget {
  const _AveriaResolucionTab({required this.incidencia, required this.asignado});

  final IncidenciaVehiculoEntity incidencia;
  final String asignado;

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity i = incidencia;
    return GestionDetailBody(
      children: <Widget>[
        const GestionDetailSection(title: 'Asignación'),
        GestionDetailField(label: 'Asignado a', value: asignado.isEmpty ? null : asignado),
        GestionDetailField(
          label: 'Fecha asignación',
          value: i.fechaAsignacion == null ? null : GestionFormatters.fecha(i.fechaAsignacion),
        ),
        GestionDetailField(label: 'Taller', value: i.tallerResponsable),
        const GestionDetailSection(title: 'Resolución'),
        GestionDetailField(
          label: 'Fecha resolución',
          value: i.fechaResolucion == null ? null : GestionFormatters.fecha(i.fechaResolucion),
        ),
        GestionDetailField(label: 'Coste', value: i.costoReparacion == null ? null : flotaMoneda(i.costoReparacion)),
        const GestionDetailSection(title: 'Solución aplicada'),
        FlotaNotes(i.solucionAplicada),
      ],
    );
  }
}
