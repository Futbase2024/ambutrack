import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/reposicion/solicitud_reposicion_fila.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final DateFormat _fechaHora = DateFormat('dd/MM/yyyy HH:mm');

/// Pedido de varias líneas: cabecera con vehículo, solicitante y observaciones y cada línea con sus acciones
class PedidoReposicionGrupo extends StatelessWidget {
  const PedidoReposicionGrupo({required this.grupo, super.key});

  final GrupoSolicitudesReposicion grupo;

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity p = grupo.primera;
    final TextStyle detalle = GoogleFonts.inter(fontSize: 12, color: AppColors.onSurfaceMuted);
    final String solicitante = p.solicitanteNombre == null ? '' : ' · ${p.solicitanteNombre!.toUpperCase()}';
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: AppColors.primary, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            color: AppColors.primary.withValues(alpha: 0.05),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Pedido de ${grupo.solicitudes.length} productos · ${p.matricula ?? ''}',
                  style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
                Text(
                  '${grupo.pendientes} pendientes · ${_fechaHora.format(p.createdAt)}$solicitante',
                  style: detalle,
                ),
                if (p.observaciones != null)
                  Text('"${p.observaciones}"', style: detalle.copyWith(color: AppColors.onSurface)),
              ],
            ),
          ),
          for (final SolicitudReposicionEntity s in grupo.solicitudes)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: SolicitudReposicionFila(solicitud: s, enPedido: true),
            ),
        ],
      ),
    );
  }
}
