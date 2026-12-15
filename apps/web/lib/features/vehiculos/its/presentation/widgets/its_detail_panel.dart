import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_presentacion.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Ficha lateral con la situación de la ITS del vehículo seleccionado
class ItsDetailPanel extends StatelessWidget {
  const ItsDetailPanel({required this.item, required this.onHistorial, required this.onRegistrar, super.key});

  final ItsEstadoVehiculoEntity? item;
  final VoidCallback onHistorial;

  /// null si el usuario no puede registrar ITS
  final VoidCallback? onRegistrar;

  @override
  Widget build(BuildContext context) {
    final ItsEstadoVehiculoEntity? e = item;
    if (e == null) {
      return const GestionDetailEmpty(message: 'Selecciona un vehículo para ver su ITS');
    }
    return GestionDetailPanel(
      key: ValueKey<String>(e.vehiculoId),
      title: ItsPresentacion.vehiculo(e),
      badges: <Widget>[ItsEstadoBadge(estado: e.estado)],
      tabs: <GestionDetailTab>[GestionDetailTab(label: 'ITS', child: ItsEstadoDetalle(estado: e))],
      actions: <Widget>[
        FlotaPanelButton(icon: Icons.history, label: 'Historial', onPressed: onHistorial),
        if (onRegistrar != null) FlotaPanelButton(icon: Icons.add, label: 'Registrar ITS', onPressed: onRegistrar),
      ],
    );
  }
}

/// Campos con la situación de la ITS de un vehículo (ficha lateral y ficha de vehículo)
class ItsEstadoDetalle extends StatelessWidget {
  const ItsEstadoDetalle({required this.estado, super.key});

  final ItsEstadoVehiculoEntity estado;

  @override
  Widget build(BuildContext context) {
    final ItsEstadoVehiculoEntity e = estado;
    return GestionDetailBody(
      children: <Widget>[
        const GestionDetailSection(title: 'Situación'),
        GestionDetailField(label: 'Estado', child: ItsEstadoBadge(estado: e.estado)),
        GestionDetailField(label: 'Asignable', value: e.estado.bloqueaAsignacion ? 'No (ITS bloqueante)' : 'Sí'),
        GestionDetailField(label: 'Vencimiento', value: GestionFormatters.fecha(e.fechaVencimiento)),
        GestionDetailField(label: 'Días', value: ItsPresentacion.dias(e.diasRestantes)),
        GestionDetailField(label: 'Intervalo', value: '${e.itsIntervaloMeses} meses'),
        const GestionDetailSection(title: 'Última inspección'),
        GestionDetailField(label: 'Fecha', value: GestionFormatters.fecha(e.fechaInspeccion)),
        GestionDetailField(
          label: 'Resultado',
          child: e.resultado == null
              ? null
              : GestionDotLabel(label: e.resultado!.etiqueta, color: ItsPresentacion.colorResultado(e.resultado)),
        ),
        GestionDetailField(label: 'Entidad', value: e.entidadCertificadora),
        GestionDetailField(label: 'Nº certificado', value: e.numeroCertificado),
        GestionDetailField(label: 'Def. pendientes', value: '${e.deficienciasPendientes}'),
        GestionDetailField(label: 'Certificado', value: e.documentoPath == null ? 'No adjunto' : 'Adjunto'),
      ],
    );
  }
}
