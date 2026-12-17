import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../routes/jefe_mantenimiento_routes.dart';
import '../cubit/jm_inicio_cubit.dart';
import '../utils/jm_resumen_flota.dart';
import 'jm_tiles.dart';

/// "Urgente": incidencias de prioridad alta o crítica sin resolver (las más antiguas primero)
class JmUrgentesSeccion extends StatelessWidget {
  const JmUrgentesSeccion({super.key, required this.urgentes, required this.total});

  final List<JmIncidenciaConVehiculo> urgentes;

  /// Urgentes abiertas en total (la lista viene recortada)
  final int total;

  @override
  Widget build(BuildContext context) {
    return JefaturaBloque(
      titulo: 'Urgente',
      detalle: '$total prioridad alta',
      colorDetalle: total > 0 ? AppColors.emergency : null,
      child: urgentes.isEmpty
          ? const JefaturaTodoEnOrden('No hay incidencias urgentes abiertas.')
          : JefaturaListaTarjeta(
              colorBorde: AppColors.error.withValues(alpha: 0.4),
              filas: <Widget>[
                for (final JmIncidenciaConVehiculo u in urgentes)
                  JmIncidenciaTile(
                    item: u,
                    onTap: () => context.push<void>('/jefe-mantenimiento/incidencias/${u.incidencia.id}'),
                  ),
                if (total > urgentes.length)
                  _VerTodo(
                    texto: 'Ver las $total incidencias urgentes',
                    onTap: () => context.go('/jefe-mantenimiento/incidencias'),
                  ),
              ],
            ),
    );
  }
}

/// "Próximos vencimientos": ITV, seguros, homologaciones y revisiones en ≤30 días, con barra de urgencia
class JmVencimientosSeccion extends StatelessWidget {
  const JmVencimientosSeccion({super.key, required this.vencimientos, required this.total});

  final List<AlertaMantenimientoEntity> vencimientos;

  /// Vencimientos en total (la lista viene recortada)
  final int total;

  /// Abre la lista completa (y el detalle de [id], si llega) y recarga el Inicio al volver
  Future<void> _abrir(BuildContext context, {String? id}) async {
    await context.push<void>(rutaVencimientosMantenimiento, extra: id);
    if (context.mounted) {
      await context.read<JmInicioCubit>().cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return JefaturaBloque(
      titulo: 'Próximos vencimientos',
      detalle: 'Próx. 30 días',
      child: vencimientos.isEmpty
          ? const JefaturaTodoEnOrden('Nada vence en los próximos 30 días.')
          : AppTarjeta(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final AlertaMantenimientoEntity a in vencimientos)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: JmVencimientoBarra(
                        alerta: a,
                        onTap: () => _abrir(context, id: a.id),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => _abrir(context),
                      child: Text(total > vencimientos.length ? 'Ver los $total vencimientos' : 'Ver todos'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Última fila de una tarjeta: enlace a la lista completa
class _VerTodo extends StatelessWidget {
  const _VerTodo({required this.texto, required this.onTap});

  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(texto, style: JefaturaTexto.labelMd.copyWith(color: AppColors.primary)),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
