import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

/// Capa de teselas de OpenStreetMap común a todos los mapas de la web.
///
/// No aborta las teselas obsoletas al hacer zoom o desplazar: en web esa
/// cancelación lanza una excepción interna que detiene el depurador. Los
/// fallos de descarga se ignoran (la tesela queda vacía).
///
/// Cada capa tiene su propio proveedor porque [TileLayer] lo libera al
/// desmontarse.
class CapaTeselasOsm extends StatefulWidget {
  const CapaTeselasOsm({this.maxZoom = 19, this.tileBuilder, super.key});

  final double maxZoom;

  /// Permite decorar cada tesela (p. ej. desaturarla)
  final TileBuilder? tileBuilder;

  @override
  State<CapaTeselasOsm> createState() => _CapaTeselasOsmState();
}

class _CapaTeselasOsmState extends State<CapaTeselasOsm> {
  late final NetworkTileProvider _teselas = NetworkTileProvider(
    abortObsoleteRequests: false,
    silenceExceptions: true,
  );

  @override
  Widget build(BuildContext context) {
    return TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.ambutrack.web',
      tileProvider: _teselas,
      maxZoom: widget.maxZoom,
      tileBuilder: widget.tileBuilder,
    );
  }
}
