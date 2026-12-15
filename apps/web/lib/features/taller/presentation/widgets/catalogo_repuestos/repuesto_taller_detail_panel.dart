import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/administracion/auditoria/presentation/widgets/historial/registro_historial_tab.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_columns.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_columns.dart';
import 'package:material_ui/material_ui.dart';

/// Ficha lateral del repuesto seleccionado
class RepuestoTallerDetailPanel extends StatelessWidget {
  const RepuestoTallerDetailPanel({
    required this.repuesto,
    required this.proveedores,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final RepuestoTallerEntity? repuesto;

  /// Nombre de cada proveedor de taller por id
  final Map<String, String> proveedores;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final RepuestoTallerEntity? r = repuesto;
    if (r == null) {
      return const GestionDetailEmpty(message: 'Selecciona un repuesto para ver su ficha');
    }
    return GestionDetailPanel(
      key: ValueKey<String>(r.id),
      title: r.nombre,
      badges: <Widget>[
        GestionDotLabel(label: r.familia.displayName, color: familiaRepuestoColor(r.familia)),
        TallerEstadoDot(activo: r.activo),
      ],
      tabs: <GestionDetailTab>[
        GestionDetailTab(
          label: 'General',
          child: _RepuestoGeneralTab(repuesto: r, proveedor: proveedores[r.proveedorId]),
        ),
        GestionDetailTab(
          label: 'Cambios',
          child: RegistroHistorialTab(tabla: 'trepuestos_taller', registroId: r.id),
        ),
      ],
      actions: <Widget>[
        OutlinedButton.icon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Editar'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize: const Size(0, 34),
            textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        OutlinedButton.icon(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline, size: 16),
          label: const Text('Eliminar'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: BorderSide(color: AppColors.error.withValues(alpha: 0.4)),
            minimumSize: const Size(0, 34),
            textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _RepuestoGeneralTab extends StatelessWidget {
  const _RepuestoGeneralTab({required this.repuesto, required this.proveedor});

  final RepuestoTallerEntity repuesto;
  final String? proveedor;

  @override
  Widget build(BuildContext context) {
    final RepuestoTallerEntity r = repuesto;
    final bool hayDescripcion = r.descripcion?.trim().isNotEmpty ?? false;
    return GestionDetailBody(
      children: <Widget>[
        const GestionDetailSection(title: 'Identificación'),
        GestionDetailField(label: 'Código', value: r.codigo),
        GestionDetailField(label: 'Familia', value: r.familia.displayName),
        const GestionDetailSection(title: 'Stock'),
        GestionDetailField(label: 'Disponible', value: '${r.stockActual}'),
        GestionDetailField(label: 'Mínimo', value: '${r.stockMinimo}'),
        GestionDetailField(label: 'Ubicación', value: r.ubicacion),
        const GestionDetailSection(title: 'Compra'),
        GestionDetailField(label: 'Proveedor', value: proveedor),
        GestionDetailField(
          label: 'Precio',
          value: r.precioUnitario == null ? null : GestionFormatters.moneda(r.precioUnitario!),
        ),
        const GestionDetailSection(title: 'Descripción'),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            GestionFormatters.texto(r.descripcion),
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: !hayDescripcion
                  ? AppColors.gray300
                  : (r.pendienteRevision ? AppColors.warning : AppColors.gray800),
            ),
          ),
        ),
        const GestionDetailSection(title: 'Registro'),
        GestionDetailField(label: 'Alta', value: GestionFormatters.fecha(r.createdAt)),
        GestionDetailField(
          label: 'Modificado',
          value: r.updatedAt == null ? null : GestionFormatters.fecha(r.updatedAt),
        ),
      ],
    );
  }
}
