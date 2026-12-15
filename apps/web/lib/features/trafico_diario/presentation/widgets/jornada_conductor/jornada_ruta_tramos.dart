import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/models/traslado_con_ruta_info.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_fases.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:material_ui/material_ui.dart';

/// Lista de tramos de la ruta con tiempos estimados y reales
class JornadaRutaTramos extends StatelessWidget {
  const JornadaRutaTramos({
    required this.ruta,
    required this.valores,
    required this.seleccionado,
    required this.onSeleccionar,
    super.key,
  });

  final List<TrasladoConRutaInfo> ruta;
  final PlanificarTrasladoValores valores;
  final int? seleccionado;
  final ValueChanged<int> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: ruta.length,
      itemBuilder: (BuildContext context, int i) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (i > 0) _Enlace(tramo: ruta[i]),
          _Tramo(
            tramo: ruta[i],
            valores: valores,
            seleccionado: seleccionado == ruta[i].orden,
            onTap: () => onSeleccionar(ruta[i].orden),
          ),
        ],
      ),
    );
  }
}

/// Desplazamiento en vacío desde el destino del tramo anterior
class _Enlace extends StatelessWidget {
  const _Enlace({required this.tramo});

  final TrasladoConRutaInfo tramo;

  @override
  Widget build(BuildContext context) {
    final double? km = tramo.distanciaDesdeAnteriorKm;
    final int? min = tramo.tiempoDesdeAnteriorMinutos;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 2, 0, 2),
      child: Row(
        children: <Widget>[
          Container(width: 2, height: 22, color: AppColors.gray300),
          const SizedBox(width: 12),
          Text(
            'Desplazamiento: ${km == null ? '-' : '${km.round()} km'} · '
            '${min == null ? '-' : JornadaFormat.duracion(Duration(minutes: min))}',
            style: const TextStyle(fontSize: 11, color: AppColors.gray500),
          ),
        ],
      ),
    );
  }
}

class _Tramo extends StatelessWidget {
  const _Tramo({required this.tramo, required this.valores, required this.seleccionado, required this.onTap});

  final TrasladoConRutaInfo tramo;
  final PlanificarTrasladoValores valores;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = tramo.traslado;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: seleccionado ? AppColors.primarySurface : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: seleccionado ? AppColors.primary : AppColors.gray200, width: seleccionado ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 11,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    '${tramo.orden}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  JornadaFormat.hhmm(t.horaProgramada),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.gray900),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    valores.paciente(t),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.gray800),
                  ),
                ),
                JornadaBadge(texto: JornadaFormat.estado(t.estado), color: JornadaFormat.colorEstado(t.estado)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${tramo.origen.nombre}  →  ${tramo.destino.nombre}',
              style: const TextStyle(fontSize: 11.5, color: AppColors.gray700),
            ),
            const SizedBox(height: 6),
            _Estimado(tramo: tramo),
            const SizedBox(height: 4),
            _Real(traslado: t),
          ],
        ),
      ),
    );
  }
}

class _Estimado extends StatelessWidget {
  const _Estimado({required this.tramo});

  final TrasladoConRutaInfo tramo;

  @override
  Widget build(BuildContext context) {
    final double? km = tramo.distanciaTotalTrasladoKm;
    final int? min = tramo.tiempoTotalTrasladoMinutos;
    final List<String> partes = <String>[
      if (km != null) '${km.round()} km',
      if (min != null) JornadaFormat.duracion(Duration(minutes: min)),
      if (tramo.horaEstimadaLlegada != null) 'llegada ${JornadaFormat.hhmm(tramo.horaEstimadaLlegada)}',
    ];
    return _Linea(icono: Icons.route_outlined, etiqueta: 'Estimado', texto: partes.join(' · '));
  }
}

class _Real extends StatelessWidget {
  const _Real({required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final List<HitoTraslado> hechos = JornadaFases.hitos(
      traslado,
    ).where((HitoTraslado h) => h.hora != null).toList();
    if (hechos.isEmpty) {
      return const _Linea(icono: Icons.schedule, etiqueta: 'Real', texto: 'Sin empezar');
    }
    final int? durac = JornadaFases.duracionReal(traslado);
    final String desfase = JornadaFases.textoDesfase(traslado);
    final double? km = traslado.kmTotales;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Linea(
          icono: Icons.schedule,
          etiqueta: 'Real',
          texto: <String>[
            if (desfase.isNotEmpty) 'recogida $desfase',
            if (durac != null) '$durac min',
            if (km != null && km > 0) '${km.round()} km',
          ].join(' · '),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: <Widget>[
            for (final HitoTraslado h in hechos)
              JornadaBadge(
                texto: '${h.etiqueta} ${JornadaFormat.hhmm(h.hora)}',
                color: AppColors.secondary,
                icono: h.posicion != null ? Icons.place_outlined : null,
              ),
          ],
        ),
      ],
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea({required this.icono, required this.etiqueta, required this.texto});

  final IconData icono;
  final String etiqueta;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icono, size: 14, color: AppColors.gray500),
        const SizedBox(width: 4),
        SizedBox(
          width: 62,
          child: Text(etiqueta, style: const TextStyle(fontSize: 11.5, color: AppColors.gray500)),
        ),
        Expanded(
          child: Text(
            texto.isEmpty ? '-' : texto,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.gray800),
          ),
        ),
      ],
    );
  }
}
