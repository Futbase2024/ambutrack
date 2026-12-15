import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/administracion/auditoria/presentation/widgets/historial/registro_historial_tab.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/vehiculo_its_tab.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/export/vehiculo_qr_print.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_equipamiento_tab.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_gestion_columns.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_related_tabs.dart';
import 'package:material_ui/material_ui.dart';

/// Ficha lateral del vehículo seleccionado
class VehiculoDetailPanel extends StatelessWidget {
  const VehiculoDetailPanel({
    required this.vehiculo,
    required this.onStock,
    required this.onExport,
    required this.onOpenFicha,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  final VehiculoEntity? vehiculo;

  /// null si el usuario no puede editar (botón oculto)
  final VoidCallback? onEdit;

  /// null si el usuario no puede eliminar (botón oculto)
  final VoidCallback? onDelete;
  final VoidCallback onStock;
  final VoidCallback onExport;

  /// Abre la ficha completa del vehículo en su propia pantalla
  final VoidCallback onOpenFicha;

  @override
  Widget build(BuildContext context) {
    final VehiculoEntity? v = vehiculo;
    if (v == null) {
      return const GestionDetailEmpty(message: 'Selecciona un vehículo para ver su ficha');
    }
    return GestionDetailPanel(
      key: ValueKey<String>(v.id),
      title: '${v.matricula} · ${v.marca} ${v.modelo}',
      badges: <Widget>[
        VehiculoEstadoDot(estado: v.estado),
        GestionDotLabel(label: GestionFormatters.texto(v.tipoVehiculo), color: vehiculoTipoColor),
      ],
      tabs: <GestionDetailTab>[
        GestionDetailTab(label: 'General', child: _VehiculoGeneralTab(vehiculo: v)),
        GestionDetailTab(label: 'ITV', child: VehiculoItvTab(vehiculoId: v.id)),
        GestionDetailTab(label: 'ITS', child: VehiculoItsTab(vehiculoId: v.id)),
        GestionDetailTab(label: 'Documentos', child: VehiculoDocumentosTab(vehiculoId: v.id)),
        GestionDetailTab(label: 'Reparaciones', child: VehiculoReparacionesTab(vehiculoId: v.id)),
        GestionDetailTab(
          label: 'Equipamiento',
          child: VehiculoEquipamientoTab(vehiculoId: v.id, onOpen: onStock),
        ),
        GestionDetailTab(label: 'Cambios', child: RegistroHistorialTab(tabla: 'tvehiculos', registroId: v.id)),
      ],
      primaryAction: FilledButton.icon(
        onPressed: onOpenFicha,
        icon: const Icon(Icons.open_in_full_rounded, size: 16),
        label: const Text('Abrir ficha completa'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          minimumSize: const Size(0, 36),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      actions: <Widget>[
        if (onEdit != null) FlotaPanelButton.edit(onPressed: onEdit),
        FlotaPanelButton(icon: Icons.file_download_outlined, label: 'Exportar ficha', onPressed: onExport),
        FlotaPanelButton(icon: Icons.qr_code_2, label: 'Imprimir QR', onPressed: () => imprimirQrVehiculo(v)),
        if (onDelete != null) FlotaPanelButton.delete(onPressed: onDelete),
      ],
    );
  }
}

class _VehiculoGeneralTab extends StatelessWidget {
  const _VehiculoGeneralTab({required this.vehiculo});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    final VehiculoEntity v = vehiculo;
    return GestionDetailBody(
      children: <Widget>[
        const GestionDetailSection(title: 'Identificación'),
        GestionDetailField(label: 'Matrícula', value: v.matricula),
        GestionDetailField(label: 'Nº interno', value: v.numeroInterno),
        GestionDetailField(label: 'Alias', value: v.alias),
        GestionDetailField(label: 'Bastidor', value: v.numeroBastidor),
        const GestionDetailSection(title: 'Vehículo'),
        GestionDetailField(label: 'Marca', value: v.marca),
        GestionDetailField(label: 'Modelo', value: v.modelo),
        GestionDetailField(label: 'Año', value: '${v.anioFabricacion}'),
        GestionDetailField(label: 'Tipo', value: v.tipoVehiculo),
        GestionDetailField(label: 'Categoría', value: v.categoria),
        GestionDetailField(label: 'Clasificación', value: v.clasificacion),
        GestionDetailField(label: 'Pasajeros', value: v.capacidadPasajeros?.toString()),
        GestionDetailField(label: 'Camillas', value: v.capacidadCamilla?.toString()),
        const GestionDetailSection(title: 'Uso'),
        GestionDetailField(label: 'Km actual', value: _opt(flotaKm(v.kmActual))),
        GestionDetailField(label: 'Ubicación', value: v.ubicacionActual),
        GestionDetailField(label: 'Adquisición', value: _fecha(v.fechaAdquisicion)),
        const GestionDetailSection(title: 'Vencimientos'),
        GestionDetailField(label: 'Caducidad', child: VehiculoFechaVencimiento(fecha: v.fechaCaducidad)),
        GestionDetailField(label: 'Próxima ITV', child: VehiculoFechaVencimiento(fecha: v.proximaItv)),
        GestionDetailField(
          label: 'Seguro',
          child: VehiculoFechaVencimiento(fecha: v.fechaVencimientoSeguro),
        ),
        GestionDetailField(label: 'Homologación', value: v.homologacionSanitaria),
        GestionDetailField(
          label: 'Venc. homolog.',
          child: VehiculoFechaVencimiento(fecha: v.fechaVencimientoHomologacion),
        ),
        const GestionDetailSection(title: 'Mantenimiento'),
        GestionDetailField(label: 'Último', value: _fecha(v.ultimoMantenimiento)),
        GestionDetailField(label: 'Próximo', value: _fecha(v.proximoMantenimiento)),
        GestionDetailField(label: 'Km próximo', value: _opt(flotaKm(v.kmProximoMantenimiento))),
        ..._equipamiento(v.equipamiento),
        const GestionDetailSection(title: 'Observaciones'),
        FlotaNotes(v.observaciones),
        const GestionDetailSection(title: 'Registro'),
        GestionDetailField(label: 'Alta', value: GestionFormatters.fecha(v.createdAt)),
        GestionDetailField(label: 'Modificado', value: GestionFormatters.fecha(v.updatedAt)),
      ],
    );
  }

  static String? _fecha(DateTime? f) => f == null ? null : GestionFormatters.fecha(f);

  static String? _opt(String s) => s == GestionFormatters.vacio ? null : s;

  static List<Widget> _equipamiento(Map<String, dynamic>? equipamiento) {
    if (equipamiento == null || equipamiento.isEmpty) {
      return const <Widget>[];
    }
    return <Widget>[
      const GestionDetailSection(title: 'Equipamiento'),
      for (final MapEntry<String, dynamic> e in equipamiento.entries)
        GestionDetailField(label: e.key, value: e.value?.toString()),
    ];
  }
}
