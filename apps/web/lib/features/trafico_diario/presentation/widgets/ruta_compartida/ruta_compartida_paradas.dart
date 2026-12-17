import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final DateFormat _hhmm = DateFormat('HH:mm');

String _hora(DateTime? d) => d == null ? '--:--' : _hhmm.format(d);

/// Resumen: tiempo total, ahorro y si el orden es óptimo
class RutaCompartidaResumen extends StatelessWidget {
  const RutaCompartidaResumen({required this.propuesta, super.key});

  final PropuestaRutaCompartida propuesta;

  @override
  Widget build(BuildContext context) {
    final RutaCompartida r = propuesta.ruta;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: <Widget>[
        _Dato(icono: Icons.flag_outlined, texto: '${r.paradas.length} paradas', color: AppColors.gray700),
        _Dato(icono: Icons.schedule, texto: '${r.minutosTotales} min en total', color: AppColors.primary),
        if (r.minutosAhorrados > 0)
          _Dato(
            icono: Icons.savings_outlined,
            texto: 'Ahorra ${r.minutosAhorrados} min frente a hacerlos por separado',
            color: AppColors.success,
          ),
        _Dato(
          icono: r.optima ? Icons.verified_outlined : Icons.auto_graph,
          texto: r.optima ? 'Orden óptimo' : 'Orden aproximado (muchos traslados)',
          color: AppColors.gray700,
        ),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.texto, required this.color});

  final IconData icono;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 4),
          Text(texto, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

/// Lista de paradas en orden, con salida, hora estimada y pacientes a bordo.
///
/// Con [onReordenar] las paradas se arrastran para cambiar el orden; con [onQuitar]
/// cada recogida tiene un botón para sacar ese traslado de la ruta.
class RutaCompartidaParadas extends StatelessWidget {
  const RutaCompartidaParadas({required this.propuesta, this.onQuitar, this.onReordenar, super.key});

  final PropuestaRutaCompartida propuesta;
  final ValueChanged<String>? onQuitar;
  final ValueChanged<List<ParadaRuta>>? onReordenar;

  /// `hasta` ya viene ajustado tras quitar el elemento (onReorderItem)
  void _mover(int desde, int hasta) {
    final List<ParadaRuta> orden = List<ParadaRuta>.of(propuesta.ruta.paradas);
    final ParadaRuta p = orden.removeAt(desde);
    orden.insert(hasta, p);
    onReordenar?.call(orden);
  }

  @override
  Widget build(BuildContext context) {
    final List<ParadaRuta> paradas = propuesta.ruta.paradas;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _FilaParada(
          numero: null,
          color: AppColors.gray800,
          titulo: propuesta.salidaGps ? 'Salida desde la posición actual' : 'Salida (sin GPS)',
          subtitulo: propuesta.salidaGps ? 'Última posición GPS del vehículo' : 'Se empieza en la primera recogida',
          hora: _hora(propuesta.horaSalida),
        ),
        const Divider(height: 1, color: AppColors.gray200),
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            itemCount: paradas.length,
            onReorderItem: onReordenar == null ? (int _, int _) {} : _mover,
            itemBuilder: (BuildContext _, int i) {
              final ParadaRuta p = paradas[i];
              return _ParadaArrastrable(
                key: ValueKey<String>('${p.pasajero.id}-${p.esRecogida}'),
                indice: i,
                parada: p,
                propuesta: propuesta,
                arrastrable: onReordenar != null,
                onQuitar: p.esRecogida && onQuitar != null ? () => onQuitar!(p.pasajero.id) : null,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Una parada de la lista con su asa de arrastre y, en las recogidas, "quitar"
class _ParadaArrastrable extends StatelessWidget {
  const _ParadaArrastrable({
    required this.indice,
    required this.parada,
    required this.propuesta,
    required this.arrastrable,
    required this.onQuitar,
    super.key,
  });

  final int indice;
  final ParadaRuta parada;
  final PropuestaRutaCompartida propuesta;
  final bool arrastrable;
  final VoidCallback? onQuitar;

  @override
  Widget build(BuildContext context) {
    final ParadaRuta p = parada;
    final TrasladoEntity? t = propuesta.traslados[p.pasajero.id];
    final DateTime? cita = t?.horaCita;
    final DateTime? programada = t?.horaProgramada?.toLocal();
    final DateTime? llegada = propuesta.horaDe(p);
    // Retraso: al dejar, sobre la cita; sin cita, al recoger, sobre la hora programada
    final int retraso = p.esRecogida
        ? (cita == null ? _minutosTarde(llegada, programada) : 0)
        : _minutosTarde(llegada, cita);
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.gray200))),
      child: Row(
        children: <Widget>[
          if (arrastrable)
            ReorderableDragStartListener(
              index: indice,
              child: const MouseRegion(
                cursor: SystemMouseCursors.grab,
                child: Padding(
                  padding: EdgeInsets.only(right: 2),
                  child: Icon(Icons.drag_indicator, size: 18, color: AppColors.gray400),
                ),
              ),
            ),
          Expanded(
            child: _FilaParada(
              numero: indice + 1,
              color: p.esRecogida ? AppColors.primary : AppColors.success,
              titulo: '${p.esRecogida ? 'Recoger' : 'Dejar'} · ${p.pasajero.nombre ?? ''}',
              subtitulo: p.punto.nombre ?? '',
              hora: _hora(llegada),
              horaColor: retraso > 0 ? AppColors.error : AppColors.gray900,
              detalle: <String>[
                if (p.esperaSegundos >= 60) 'espera ${(p.esperaSegundos / 60).round()} min',
                if (p.esRecogida && programada != null) 'programada ${_hora(programada)}',
                if (!p.esRecogida && cita != null) 'cita ${_hora(cita)}',
                if (retraso > 0) '$retraso min tarde',
                '${p.aBordo} a bordo',
                if (p.pasajero.camilla) 'camilla',
              ].join(' · '),
            ),
          ),
          if (onQuitar != null)
            IconButton(
              tooltip: 'Quitar de la ruta',
              visualDensity: VisualDensity.compact,
              onPressed: onQuitar,
              icon: const Icon(Icons.remove_circle_outline, size: 18, color: AppColors.gray500),
            ),
        ],
      ),
    );
  }
}

/// Minutos de retraso de [llegada] sobre la hora [objetivo] (0 = a tiempo)
int _minutosTarde(DateTime? llegada, DateTime? objetivo) {
  if (llegada == null || objetivo == null) {
    return 0;
  }
  final DateTime c = DateTime(llegada.year, llegada.month, llegada.day, objetivo.hour, objetivo.minute);
  final int min = llegada.difference(c).inMinutes;
  return min > 0 ? min : 0;
}

class _FilaParada extends StatelessWidget {
  const _FilaParada({
    required this.numero,
    required this.color,
    required this.titulo,
    required this.subtitulo,
    required this.hora,
    this.horaColor = AppColors.gray900,
    this.detalle,
  });

  final int? numero;
  final Color color;
  final String titulo;
  final String subtitulo;
  final String hora;
  final Color horaColor;
  final String? detalle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 13,
            backgroundColor: color,
            child: numero == null
                ? const Icon(Icons.local_shipping, size: 14, color: Colors.white)
                : Text('$numero', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(titulo, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
                if (subtitulo.isNotEmpty)
                  Text(subtitulo, style: const TextStyle(fontSize: 12, color: AppColors.gray700)),
                if (detalle != null && detalle!.isNotEmpty)
                  Text(detalle!, style: const TextStyle(fontSize: 11.5, color: AppColors.gray500)),
              ],
            ),
          ),
          Text(hora, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: horaColor)),
        ],
      ),
    );
  }
}
