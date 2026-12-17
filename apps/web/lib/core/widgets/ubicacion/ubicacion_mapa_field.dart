import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/mapa/capa_teselas_osm.dart';
import 'package:ambutrack_web/core/widgets/ubicacion/ubicacion_direccion_controller.dart';
import 'package:ambutrack_web/core/widgets/ubicacion/ubicacion_mapa_completo.dart';
import 'package:ambutrack_web/core/widgets/ubicacion/ubicacion_mapa_partes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Minimapa para comprobar el punto de una dirección.
///
/// "Buscar dirección" lo ubica con el buscador (queda "sin revisar"); pulsar en
/// el mapa mueve la chincheta (queda "revisada"). El punto se guarda al
/// guardar la ficha (ver [UbicacionDireccionController.persistir]).
class UbicacionMapaField extends StatefulWidget {
  const UbicacionMapaField({
    required this.controller,
    required this.consulta,
    this.contexto,
    super.key,
  });

  final UbicacionDireccionController controller;

  /// Dirección a buscar (se lee al pulsar "Buscar dirección")
  final String Function() consulta;

  /// Localidad o provincia para afinar la búsqueda
  final String? Function()? contexto;

  @override
  State<UbicacionMapaField> createState() => _UbicacionMapaFieldState();
}

class _UbicacionMapaFieldState extends State<UbicacionMapaField> {
  final MapController _mapa = MapController();

  /// Provincia de Cádiz, cuando aún no hay punto
  static const LatLng _centroPorDefecto = LatLng(36.45, -5.95);
  static const double _zoomCalle = 16;

  UbicacionDireccionController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_alCargar);
  }

  @override
  void dispose() {
    _c.removeListener(_alCargar);
    _mapa.dispose();
    super.dispose();
  }

  /// Al llegar el punto guardado, centrar el mapa en él (una sola vez)
  bool _centrado = false;
  void _alCargar() {
    final UbicacionDireccionEntity? v = _c.valor;
    if (!_centrado && v != null) {
      _centrado = true;
      _mover(v);
    }
  }

  void _mover(UbicacionDireccionEntity v) {
    try {
      _mapa.move(LatLng(v.latitud, v.longitud), _zoomCalle);
    } catch (_) {
      // El mapa aún no está pintado: initialCenter ya usará el punto
    }
  }

  Future<void> _buscar() async {
    final bool ok = await _c.buscar(widget.consulta(), contexto: widget.contexto?.call());
    final UbicacionDireccionEntity? v = _c.valor;
    if (ok && v != null && mounted) {
      _centrado = true;
      _mover(v);
    }
  }

  /// Mapa grande para afinar el punto; al volver, el minimapa se centra en él
  Future<void> _pantallaCompleta() async {
    await abrirUbicacionMapaCompleto(
      context,
      controller: _c,
      consulta: widget.consulta(),
      contexto: widget.contexto?.call(),
    );
    final UbicacionDireccionEntity? v = _c.valor;
    if (mounted && v != null) {
      _centrado = true;
      _mover(v);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (BuildContext context, Widget? _) {
        final UbicacionDireccionEntity? v = _c.valor;
        final LatLng? punto = v == null ? null : LatLng(v.latitud, v.longitud);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 200,
                decoration: BoxDecoration(border: Border.all(color: AppColors.gray300)),
                child: FlutterMap(
                  mapController: _mapa,
                  options: MapOptions(
                    initialCenter: punto ?? _centroPorDefecto,
                    initialZoom: punto == null ? 9 : _zoomCalle,
                    onTap: (TapPosition _, LatLng p) => _c.colocar(p.latitude, p.longitude),
                  ),
                  children: <Widget>[
                    const CapaTeselasOsm(),
                    if (punto != null) MarkerLayer(markers: <Marker>[UbicacionChincheta.marker(punto)]),
                    const UbicacionAtribucion(),
                    UbicacionBotonPantallaCompleta(onPressed: _pantallaCompleta),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            UbicacionBarra(
              ubicacion: v,
              buscando: _c.buscando,
              error: _c.error,
              onBuscar: _buscar,
              onConfirmar: _c.confirmar,
              onQuitar: _c.quitar,
            ),
          ],
        );
      },
    );
  }
}
