import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_formatters.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/informe_panel.dart';
import 'package:material_ui/material_ui.dart';

/// Últimos comentarios libres de las encuestas del periodo
class SatisfaccionComentariosPanel extends StatelessWidget {
  const SatisfaccionComentariosPanel({required this.comentarios, super.key});

  final List<ComentarioSatisfaccion> comentarios;

  @override
  Widget build(BuildContext context) {
    return InformePanel(
      title: 'Comentarios recientes',
      trailing: '${comentarios.length}',
      padding: EdgeInsets.zero,
      child: comentarios.isEmpty
          ? const Center(
              child: Text('Sin comentarios en el periodo', style: TextStyle(fontSize: 12, color: AppColors.gray400)),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: comentarios.length,
              separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.gray100),
              itemBuilder: (BuildContext context, int i) => _ComentarioFila(comentario: comentarios[i]),
            ),
    );
  }
}

class _ComentarioFila extends StatelessWidget {
  const _ComentarioFila({required this.comentario});

  final ComentarioSatisfaccion comentario;

  @override
  Widget build(BuildContext context) {
    final String cabecera = <String>[
      GestionFormatters.fecha(comentario.fechaServicio),
      comentario.matricula ?? 'SIN VEHÍCULO',
      if (comentario.respondidaPor != null) comentario.respondidaPor!.label,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  cabecera,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.gray500),
                ),
              ),
              _NotaBadge(nota: comentario.valoracionGlobal),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            comentario.comentario,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: AppColors.gray800),
          ),
        ],
      ),
    );
  }
}

/// Nota global (1-5) ajustada al texto
class _NotaBadge extends StatelessWidget {
  const _NotaBadge({required this.nota});

  final int? nota;

  @override
  Widget build(BuildContext context) {
    final int? n = nota;
    if (n == null) {
      return const SizedBox.shrink();
    }
    final Color color = n >= 4 ? AppColors.success : (n == 3 ? AppColors.warning : AppColors.error);
    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.star_rounded, size: 12, color: color),
              const SizedBox(width: 2),
              Text('$n/5', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
