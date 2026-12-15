import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../routes/responsable_farmacia_routes.dart';
import '../cubit/rf_inicio_cubit.dart';
import '../utils/rf_linea_stock.dart';
import 'rf_material_tile.dart';

/// Indicadores: solicitudes pendientes, material que caduca y stock bajo
class RfIndicadores extends StatelessWidget {
  const RfIndicadores({super.key, required this.state});

  final RfInicioState state;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: JefaturaKpi(
            valor: state.pendientes.length,
            etiqueta: 'Solicitudes',
            color: state.pendientes.isEmpty ? AppColors.success : AppColors.warning,
            onTap: () => context.go(rutaSolicitudesFarmacia),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: JefaturaKpi(
            valor: state.caducidades.length,
            etiqueta: 'Caducan',
            color: state.caducidades.isEmpty ? AppColors.success : AppColors.error,
            onTap: () => context.go(rutaAlmacenFarmacia),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: JefaturaKpi(
            valor: state.stockBajo.length,
            etiqueta: 'Stock bajo',
            color: state.stockBajo.isEmpty ? AppColors.success : AppColors.warning,
            onTap: () => context.go(rutaAlmacenFarmacia),
          ),
        ),
      ],
    );
  }
}

/// Solicitudes de reposición sin atender (las más antiguas primero)
class RfPendientesSeccion extends StatelessWidget {
  const RfPendientesSeccion({super.key, required this.pendientes});

  final List<SolicitudReposicionEntity> pendientes;

  static const int _maximo = 5;

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: 'Solicitudes pendientes',
      icono: Icons.inventory_2_outlined,
      color: pendientes.isEmpty ? AppColors.success : AppColors.warning,
      accion: TextButton(onPressed: () => context.go(rutaSolicitudesFarmacia), child: const Text('Ver todas')),
      child: pendientes.isEmpty
          ? const JefaturaVacio('No hay solicitudes pendientes.')
          : Column(
              children: <Widget>[
                for (final SolicitudReposicionEntity s in pendientes.take(_maximo)) _FilaPendiente(solicitud: s),
              ],
            ),
    );
  }
}

class _FilaPendiente extends StatelessWidget {
  const _FilaPendiente({required this.solicitud});

  final SolicitudReposicionEntity solicitud;

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity s = solicitud;
    return InkWell(
      onTap: () => context.go(rutaSolicitudesFarmacia),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    (s.productoNombre ?? 'Material').toUpperCase(),
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${s.cantidad} uds · ${s.matricula ?? ''} · ${antiguedad(s.createdAt)}',
                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
          ],
        ),
      ),
    );
  }
}

/// Lista corta de material del almacén con aviso (caducidad o stock bajo)
class RfMaterialAvisoSeccion extends StatelessWidget {
  const RfMaterialAvisoSeccion({
    super.key,
    required this.titulo,
    required this.icono,
    required this.color,
    required this.lineas,
    required this.vacio,
  });

  final String titulo;
  final IconData icono;
  final Color color;
  final List<RfLineaStock> lineas;
  final String vacio;

  static const int _maximo = 6;

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: titulo,
      icono: icono,
      color: color,
      accion: TextButton(onPressed: () => context.go(rutaAlmacenFarmacia), child: const Text('Ver almacén')),
      child: lineas.isEmpty
          ? JefaturaVacio(vacio)
          : Column(children: <Widget>[for (final RfLineaStock l in lineas.take(_maximo)) RfMaterialTile(linea: l)]),
    );
  }
}
