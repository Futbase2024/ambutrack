import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/mapa/capa_teselas_osm.dart';
import 'package:ambutrack_web/core/widgets/ubicacion/ubicacion_buscador_barra.dart';
import 'package:ambutrack_web/core/widgets/ubicacion/ubicacion_direccion_controller.dart';
import 'package:ambutrack_web/core/widgets/ubicacion/ubicacion_mapa_partes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Abre el mapa a pantalla completa sobre el mismo [controller] que el minimapa:
/// lo que se haga aquí (buscar, pinchar, coordenadas) queda en la ficha.
Future<void> abrirUbicacionMapaCompleto(
  BuildContext context, {
  required UbicacionDireccionController controller,
  required String consulta,
  String? contexto,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => UbicacionMapaCompleto(
      controller: controller,
      consulta: consulta,
      contexto: contexto,
    ),
  );
}

class UbicacionMapaCompleto extends StatefulWidget {
  const UbicacionMapaCompleto({
    required this.controller,
    required this.consulta,
    this.contexto,
    super.key,
  });

  final UbicacionDireccionController controller;

  /// Dirección con la que se rellena el buscador
  final String consulta;
  final String? contexto;

  @override
  State<UbicacionMapaCompleto> createState() => _UbicacionMapaCompletoState();
}

class _UbicacionMapaCompletoState extends State<UbicacionMapaCompleto> {
  static const LatLng _centroPorDefecto = LatLng(36.45, -5.95);
  static const double _zoomCalle = 17;

  final MapController _mapa = MapController();

  UbicacionDireccionController get _c => widget.controller;

  @override
  void dispose() {
    _mapa.dispose();
    super.dispose();
  }

  void _irA(LatLng p) {
    try {
      _mapa.move(p, _zoomCalle);
    } catch (_) {
      // Mapa aún sin pintar: initialCenter ya usa el punto
    }
  }

  Future<void> _buscar(String texto) async {
    final bool ok = await _c.buscar(texto, contexto: widget.contexto);
    final UbicacionDireccionEntity? v = _c.valor;
    if (ok && v != null && mounted) {
      _irA(LatLng(v.latitud, v.longitud));
    }
  }

  void _coordenadas(LatLng p) {
    _c.colocar(p.latitude, p.longitude);
    _irA(p);
  }

  @override
  Widget build(BuildContext context) {
    final UbicacionDireccionEntity? inicial = _c.valor;
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _Cabecera(),
            UbicacionBuscadorBarra(
              consultaInicial: widget.consulta,
              onBuscar: _buscar,
              onCoordenadas: _coordenadas,
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _c,
                builder: (BuildContext context, Widget? _) {
                  final UbicacionDireccionEntity? v = _c.valor;
                  final LatLng? punto = v == null ? null : LatLng(v.latitud, v.longitud);
                  return FlutterMap(
                    mapController: _mapa,
                    options: MapOptions(
                      initialCenter: inicial == null
                          ? _centroPorDefecto
                          : LatLng(inicial.latitud, inicial.longitud),
                      initialZoom: inicial == null ? 9 : _zoomCalle,
                      onTap: (TapPosition _, LatLng p) => _c.colocar(p.latitude, p.longitude),
                    ),
                    children: <Widget>[
                      const CapaTeselasOsm(),
                      if (punto != null) MarkerLayer(markers: <Marker>[UbicacionChincheta.marker(punto)]),
                      const UbicacionAtribucion(),
                    ],
                  );
                },
              ),
            ),
            _Pie(controller: _c, onBuscar: () => _buscar(widget.consulta)),
          ],
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.gray200))),
      child: Row(
        children: <Widget>[
          const Icon(Icons.location_on_outlined, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Ubicación en el mapa',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray900),
            ),
          ),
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

/// Estado del punto, coordenadas y botón para volver a la ficha
class _Pie extends StatelessWidget {
  const _Pie({required this.controller, required this.onBuscar});

  final UbicacionDireccionController controller;
  final VoidCallback onBuscar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.gray200))),
      child: ListenableBuilder(
        listenable: controller,
        builder: (BuildContext context, Widget? _) {
          final UbicacionDireccionEntity? v = controller.valor;
          return Row(
            children: <Widget>[
              Expanded(
                child: UbicacionBarra(
                  ubicacion: v,
                  buscando: controller.buscando,
                  error: controller.error,
                  onBuscar: onBuscar,
                  onConfirmar: controller.confirmar,
                  onQuitar: controller.quitar,
                ),
              ),
              const SizedBox(width: 16),
              if (v != null)
                SelectableText(
                  '${v.latitud.toStringAsFixed(6)}, ${v.longitud.toStringAsFixed(6)}',
                  style: const TextStyle(fontSize: 13, color: AppColors.gray700, fontFamily: 'monospace'),
                ),
              const SizedBox(width: 16),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Listo'),
              ),
            ],
          );
        },
      ),
    );
  }
}
