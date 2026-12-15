import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import 'equipamiento_linea_sheet.dart';
import 'equipamiento_seccion_card.dart';
import 'estado_dotacion.dart';

/// Lista de la dotación: urgentes arriba y luego cada sección del protocolo
class EquipamientoLista extends StatelessWidget {
  const EquipamientoLista({
    required this.lineas,
    required this.onRefresh,
    super.key,
  });

  final List<StockVehiculoEntity> lineas;
  final Future<void> Function() onRefresh;

  /// Agrupa por sección respetando el orden del protocolo
  Map<String, List<StockVehiculoEntity>> get _porSeccion {
    final List<StockVehiculoEntity> ordenadas = List<StockVehiculoEntity>.of(lineas)
      ..sort((StockVehiculoEntity a, StockVehiculoEntity b) {
        final int s = (a.seccionOrden ?? 999).compareTo(b.seccionOrden ?? 999);
        return s != 0 ? s : (a.orden ?? 9999).compareTo(b.orden ?? 9999);
      });
    final Map<String, List<StockVehiculoEntity>> grupos = <String, List<StockVehiculoEntity>>{};
    for (final StockVehiculoEntity l in ordenadas) {
      grupos.putIfAbsent(seccionDe(l), () => <StockVehiculoEntity>[]).add(l);
    }
    return grupos;
  }

  static bool _esDocumentacion(List<StockVehiculoEntity> lineas) =>
      lineas.isNotEmpty && lineas.every((StockVehiculoEntity l) => l.esDocumento);

  /// La documentación obligatoria va arriba, como en la hoja de revisión
  static List<MapEntry<String, List<StockVehiculoEntity>>> _documentacionPrimero(
    Map<String, List<StockVehiculoEntity>> secciones,
  ) {
    final List<MapEntry<String, List<StockVehiculoEntity>>> entradas = secciones.entries.toList();
    return <MapEntry<String, List<StockVehiculoEntity>>>[
      ...entradas.where((MapEntry<String, List<StockVehiculoEntity>> e) => _esDocumentacion(e.value)),
      ...entradas.where((MapEntry<String, List<StockVehiculoEntity>> e) => !_esDocumentacion(e.value)),
    ];
  }

  List<StockVehiculoEntity> get _urgentes => lineas
      .where((StockVehiculoEntity l) => EstadoDotacion.of(l).requiereAtencion)
      .toList()
    ..sort((StockVehiculoEntity a, StockVehiculoEntity b) =>
        EstadoDotacion.of(a).prioridad.compareTo(EstadoDotacion.of(b).prioridad));

  @override
  Widget build(BuildContext context) {
    final List<StockVehiculoEntity> urgentes = _urgentes;
    final Map<String, List<StockVehiculoEntity>> secciones = _porSeccion;
    void abrir(StockVehiculoEntity l) => mostrarEquipamientoLineaSheet(context, l);
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: <Widget>[
          if (urgentes.isNotEmpty)
            EquipamientoSeccionCard(
              titulo: 'Requieren atención',
              lineas: urgentes,
              onTapLinea: abrir,
              destacado: true,
              inicialmenteAbierta: urgentes.length <= 15,
            ),
          for (final MapEntry<String, List<StockVehiculoEntity>> s in _documentacionPrimero(secciones))
            EquipamientoSeccionCard(
              titulo: s.key,
              lineas: s.value,
              onTapLinea: abrir,
              inicialmenteAbierta: _esDocumentacion(s.value),
            ),
        ].separadosPor(const SizedBox(height: 12)),
      ),
    );
  }
}

extension on List<Widget> {
  /// Intercala [separador] entre elementos
  List<Widget> separadosPor(Widget separador) => <Widget>[
        for (int i = 0; i < length; i++) ...<Widget>[if (i > 0) separador, this[i]],
      ];
}
