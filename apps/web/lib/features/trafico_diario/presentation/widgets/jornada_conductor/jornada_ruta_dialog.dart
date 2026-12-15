import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/models/traslado_con_ruta_info.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_fases.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_mapa_marcadores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_ruta_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_ruta_tramos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Ficha grande de la ruta del conductor: mapa a casi pantalla completa y
/// panel con cada tramo (estimado frente a real). Al pulsar un tramo se centra.
class JornadaRutaDialog extends StatefulWidget {
  const JornadaRutaDialog({
    required this.conductor,
    required this.dia,
    required this.ruta,
    required this.recorrido,
    required this.ultimaUbicacion,
    required this.valores,
    required this.onImprimir,
    super.key,
  });

  final String conductor;
  final DateTime dia;
  final List<TrasladoConRutaInfo> ruta;
  final List<UbicacionVehiculoEntity> recorrido;
  final UbicacionVehiculoEntity? ultimaUbicacion;
  final PlanificarTrasladoValores valores;
  final VoidCallback onImprimir;

  static Future<void> show(BuildContext context, JornadaRutaDialog dialog) =>
      showDialog<void>(context: context, builder: (BuildContext _) => dialog);

  @override
  State<JornadaRutaDialog> createState() => _JornadaRutaDialogState();
}

class _JornadaRutaDialogState extends State<JornadaRutaDialog> {
  final MapController _mapa = MapController();
  int? _seleccionado;

  @override
  void dispose() {
    _mapa.dispose();
    super.dispose();
  }

  void _encuadrar(List<LatLng> puntos) {
    if (puntos.length > 1) {
      _mapa.fitCamera(CameraFit.coordinates(coordinates: puntos, padding: const EdgeInsets.all(64), maxZoom: 16));
    } else if (puntos.length == 1) {
      _mapa.move(puntos.first, 15);
    }
  }

  void _seleccionar(int orden) {
    final bool quitar = _seleccionado == orden;
    setState(() => _seleccionado = quitar ? null : orden);
    final TrasladoConRutaInfo? t = widget.ruta.where((TrasladoConRutaInfo r) => r.orden == orden).firstOrNull;
    _encuadrar(
      quitar || t == null
          ? JornadaRutaMapa.puntos(widget.ruta, widget.recorrido)
          : JornadaRutaMapa.puntosTramo(t),
    );
  }

  void _verTodo() {
    setState(() => _seleccionado = null);
    _encuadrar(JornadaRutaMapa.puntos(widget.ruta, widget.recorrido));
  }

  @override
  Widget build(BuildContext context) {
    final Size pantalla = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(12),
      backgroundColor: Colors.transparent,
      child: SafeArea(
        child: Container(
          width: pantalla.width,
          height: pantalla.height,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Cabecera(
                titulo: 'Ruta de ${widget.conductor}',
                subtitulo: DateFormat("EEEE d 'de' MMMM", 'es_ES').format(widget.dia),
                onVerTodo: _verTodo,
                onImprimir: widget.onImprimir,
              ),
              _Totales(ruta: widget.ruta, recorrido: widget.recorrido),
              const Divider(height: 1, color: AppColors.gray200),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: Stack(
                        children: <Widget>[
                          Positioned.fill(
                            child: JornadaRutaMapa(
                              ruta: widget.ruta,
                              recorrido: widget.recorrido,
                              ultimaUbicacion: widget.ultimaUbicacion,
                              seleccionado: _seleccionado,
                              controller: _mapa,
                              onSeleccionar: _seleccionar,
                            ),
                          ),
                          const Positioned(left: 12, bottom: 12, child: _LeyendaFlotante()),
                        ],
                      ),
                    ),
                    const VerticalDivider(width: 1, color: AppColors.gray200),
                    SizedBox(
                      width: 430,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                            child: JornadaSeccionTitulo(texto: 'Tramos de la ruta', icono: Icons.alt_route),
                          ),
                          Expanded(
                            child: JornadaRutaTramos(
                              ruta: widget.ruta,
                              valores: widget.valores,
                              seleccionado: _seleccionado,
                              onSeleccionar: _seleccionar,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.titulo, required this.subtitulo, required this.onVerTodo, required this.onImprimir});

  final String titulo;
  final String subtitulo;
  final VoidCallback onVerTodo;
  final VoidCallback onImprimir;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
      decoration: const BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.map_outlined, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  titulo,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
                Text(subtitulo, style: const TextStyle(fontSize: 12.5, color: AppColors.gray600)),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: onVerTodo,
            icon: const Icon(Icons.zoom_out_map, size: 18),
            label: const Text('Ver toda la ruta'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onImprimir,
            icon: const Icon(Icons.print_outlined, size: 18),
            label: const Text('Imprimir informe'),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: AppColors.gray600),
          ),
        ],
      ),
    );
  }
}

/// Totales: km y tiempo estimados, km GPS reales y horas reales de inicio/fin
class _Totales extends StatelessWidget {
  const _Totales({required this.ruta, required this.recorrido});

  final List<TrasladoConRutaInfo> ruta;
  final List<UbicacionVehiculoEntity> recorrido;

  double get _kmGps {
    const Distance d = Distance();
    double km = 0;
    for (int i = 1; i < recorrido.length; i++) {
      final UbicacionVehiculoEntity a = recorrido[i - 1];
      final UbicacionVehiculoEntity b = recorrido[i];
      km += d.as(LengthUnit.Kilometer, LatLng(a.latitud, a.longitud), LatLng(b.latitud, b.longitud));
    }
    return km;
  }

  @override
  Widget build(BuildContext context) {
    double km = 0;
    int min = 0;
    for (final TrasladoConRutaInfo t in ruta) {
      km += (t.distanciaTotalTrasladoKm ?? 0) + (t.distanciaDesdeAnteriorKm ?? 0);
      min += (t.tiempoTotalTrasladoMinutos ?? 0) + (t.tiempoDesdeAnteriorMinutos ?? 0);
    }
    final List<DateTime> reales = <DateTime>[
      for (final TrasladoConRutaInfo t in ruta)
        for (final HitoTraslado h in JornadaFases.hitos(t.traslado)) ?h.hora,
    ]..sort();
    final List<(String, String)> datos = <(String, String)>[
      ('Tramos', '${ruta.length}'),
      ('Km planificados', '${km.round()}'),
      ('Tiempo estimado', JornadaFormat.duracion(Duration(minutes: min))),
      ('Km GPS reales', recorrido.length < 2 ? '-' : '${_kmGps.round()}'),
      ('Inicio real', reales.isEmpty ? '-' : JornadaFormat.hhmm(reales.first)),
      ('Fin real', reales.isEmpty ? '-' : JornadaFormat.hhmm(reales.last)),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: <Widget>[
          for (final (String, String) d in datos)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    d.$2,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                  Text(d.$1, style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LeyendaFlotante extends StatelessWidget {
  const _LeyendaFlotante();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
        boxShadow: <BoxShadow>[BoxShadow(color: AppColors.gray900.withValues(alpha: 0.12), blurRadius: 6)],
      ),
      child: const LeyendaMapaJornada(detallada: true),
    );
  }
}
