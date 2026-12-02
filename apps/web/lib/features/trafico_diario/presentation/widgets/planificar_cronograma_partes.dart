part of 'planificar_cronograma.dart';

/// Regla de horas
class _Regla extends StatelessWidget {
  const _Regla({required this.escala});

  final _Escala escala;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      decoration: const BoxDecoration(
        color: AppColors.tableHeaderBg,
        border: Border(bottom: BorderSide(color: AppColors.gray300)),
      ),
      child: Row(
        children: <Widget>[
          const SizedBox(
            width: _kEtiqueta,
            child: Padding(
              padding: EdgeInsets.only(left: 12),
              child: Text(
                'CONDUCTOR',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.tableHeaderText),
              ),
            ),
          ),
          for (int h = escala.desde; h < escala.hasta; h++)
            Container(
              width: _kHora,
              padding: const EdgeInsets.only(left: 4),
              alignment: Alignment.centerLeft,
              decoration: const BoxDecoration(
                border: Border(left: BorderSide(color: AppColors.gray200)),
              ),
              child: Text(
                '${h.toString().padLeft(2, '0')}:00',
                style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
              ),
            ),
        ],
      ),
    );
  }
}

/// Nombre y vehículo del conductor de una fila
class _EtiquetaFila extends StatelessWidget {
  const _EtiquetaFila({required this.titulo, required this.subtitulo, required this.destacada});

  final String titulo;
  final String subtitulo;
  final bool destacada;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _kEtiqueta,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: AppColors.gray300)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: destacada ? AppColors.warning : AppColors.gray900,
            ),
          ),
          Text(
            subtitulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.gray500),
          ),
        ],
      ),
    );
  }
}

/// Bloque de un traslado en el cronograma
class _BloqueTraslado extends StatelessWidget {
  const _BloqueTraslado({required this.traslado, required this.crono});

  final TrasladoEntity traslado;
  final PlanificarCronograma crono;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final DateTime h = t.horaProgramada!.toLocal();
    final String hora = '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}';
    final bool ida = (t.tipoTraslado ?? '').toLowerCase() == 'ida';
    final bool aviso = crono.analisis.conflictos.containsKey(t.id) || crono.analisis.urgentes.contains(t.id);
    final Color color = TrasladoGestion.estadoColor(t.estado);
    final List<String> avisos = <String>[...?crono.analisis.conflictos[t.id]];
    final Widget bloque = Tooltip(
      message: <String>[
        '$hora ${ida ? 'IDA' : 'VUELTA'} · ${crono.paciente(t)}',
        TrasladoGestion.estadoLabel(t.estado),
        ...avisos,
      ].join('\n'),
      child: InkWell(
        onTap: () => crono.onDetalle(t),
        child: Container(
          width: _kHora * 0.9,
          height: _kCarril - 4,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(4),
            border: Border(left: BorderSide(color: aviso ? AppColors.error : color, width: 3)),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                ida ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                size: 12,
                color: ida ? AppColors.success : AppColors.error,
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  '$hora ${crono.paciente(t)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.gray900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final GrupoPlanificacion g = GrupoPlanificacion.of(t);
    if (g == GrupoPlanificacion.finalizados || g == GrupoPlanificacion.enCurso) {
      return bloque;
    }
    return Draggable<TrasladosArrastrados>(
      data: TrasladosArrastrados(<String>[t.id]),
      feedback: Material(
        color: Colors.transparent,
        child: Opacity(opacity: 0.85, child: bloque),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: bloque),
      child: bloque,
    );
  }
}
