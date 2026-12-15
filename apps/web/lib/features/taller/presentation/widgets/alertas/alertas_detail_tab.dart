import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alerta_presentacion.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Pestaña "Detalle" de la ficha de alerta: datos, gestión y criterio
class AlertasDetailTab extends StatelessWidget {
  const AlertasDetailTab({required this.alerta, super.key});

  final AlertaMantenimientoEntity alerta;

  @override
  Widget build(BuildContext context) {
    final AlertaMantenimientoEntity a = alerta;
    final String? nota = a.nota?.trim();
    return GestionDetailBody(
      children: <Widget>[
        const GestionDetailSection(title: 'Alerta'),
        TallerDetailText(a.detalle),
        GestionDetailField(label: 'Tipo', value: a.tipo.displayName),
        GestionDetailField(label: 'Severidad', value: a.severidad.displayName),
        GestionDetailField(label: 'Vehículo', value: a.vehiculoMatricula),
        if (a.esPlazo) GestionDetailField(label: 'Fecha límite', value: GestionFormatters.fecha(a.fechaLimite)),
        GestionDetailField(label: a.esPlazo ? 'Plazo' : 'Tiempo', value: a.diasTexto),
        const GestionDetailSection(title: 'Gestión'),
        GestionDetailField(label: 'Estado', value: a.estado.displayName),
        if (a.estado == EstadoAlertaMantenimiento.pospuesta)
          GestionDetailField(label: 'Pospuesta hasta', value: GestionFormatters.fecha(a.pospuestaHasta)),
        if (a.gestionadaAt != null) ...<Widget>[
          GestionDetailField(label: 'Gestionada por', value: a.gestionadaPorNombre),
          GestionDetailField(label: 'Gestionada el', value: GestionFormatters.fecha(a.gestionadaAt)),
        ],
        GestionDetailField(label: 'Detectada', value: GestionFormatters.fecha(a.primeraDeteccion)),
        if (a.resueltaAt != null) GestionDetailField(label: 'Resuelta', value: GestionFormatters.fecha(a.resueltaAt)),
        if (nota != null && nota.isNotEmpty) ...<Widget>[
          const GestionDetailSection(title: 'Nota'),
          TallerDetailText(nota),
        ],
        if (a.datos.isNotEmpty) ...<Widget>[
          const GestionDetailSection(title: 'Datos relacionados'),
          for (final MapEntry<String, String> e in a.datos.entries) GestionDetailField(label: e.key, value: e.value),
        ],
        const GestionDetailSection(title: 'Criterio'),
        TallerDetailText(criterioAlerta(a)),
        if (a.estado == EstadoAlertaMantenimiento.resuelta)
          const TallerDetailText(
            'Resuelta automáticamente: la causa ha desaparecido (p. ej. fecha renovada u orden cerrada).',
          ),
      ],
    );
  }
}
