import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/caducidad_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/linea_control_farmacia.dart';

/// Convierte la hoja leída (o el estado del almacén) en líneas de revisión y estas en lo que se graba
class PreparadorControlFarmacia {
  const PreparadorControlFarmacia();

  /// Separación entre filas para poder intercalar productos nuevos
  static const int pasoOrden = 10;

  /// Líneas a partir de la lectura con IA de la hoja en papel.
  /// [stock]: unidades en el almacén por producto (los que no aparecen tienen 0).
  List<LineaControlFarmacia> desdeLectura(
    List<FilaControlFarmacia> filas,
    Map<String, int> stock,
    Map<String, String> nombresCatalogo,
  ) {
    final List<LineaControlFarmacia> lineas = <LineaControlFarmacia>[];
    for (int i = 0; i < filas.length; i++) {
      final FilaControlFarmacia f = filas[i];
      final List<DateTime> fechas = <DateTime>[];
      bool fechaRara = false;
      for (final String texto in f.caducidades) {
        final DateTime? d = CaducidadFarmacia.leer(texto);
        if (d == null) {
          fechaRara = true;
        } else {
          fechas.add(d);
        }
      }
      final String? producto = nombresCatalogo.containsKey(f.productoId) ? f.productoId : null;
      lineas.add(
        LineaControlFarmacia(
          indice: i,
          seccion: f.seccion.isEmpty ? 'OTROS' : f.seccion,
          orden: (i + 1) * pasoOrden,
          nombreHoja: f.nombre,
          productoId: producto,
          productoNombre: producto == null ? null : nombresCatalogo[producto],
          cantidad: f.total,
          caducidades: CaducidadFarmacia.ordenar(fechas),
          cantidadActual: producto == null ? null : (stock[producto] ?? 0),
          dudosa: f.dudosa || fechaRara,
        ),
      );
    }
    return lineas;
  }

  /// Líneas del recuento manual: lo que hay ahora en el almacén para cada producto de la hoja
  List<LineaControlFarmacia> desdeEstado(List<EstadoControlFarmaciaEntity> estado) {
    final List<EstadoControlFarmaciaEntity> ordenado = <EstadoControlFarmaciaEntity>[...estado]
      ..sort((EstadoControlFarmaciaEntity a, EstadoControlFarmaciaEntity b) => a.orden.compareTo(b.orden));
    return <LineaControlFarmacia>[
      for (int i = 0; i < ordenado.length; i++)
        LineaControlFarmacia(
          indice: i,
          seccion: ordenado[i].seccion,
          orden: ordenado[i].orden,
          nombreHoja: ordenado[i].nombreHoja ?? ordenado[i].nombre,
          productoId: ordenado[i].productoId,
          productoNombre: ordenado[i].nombre,
          cantidad: ordenado[i].cantidad,
          caducidades: ordenado[i].caducidades,
          cantidadActual: ordenado[i].cantidad,
        ),
    ];
  }

  /// Productos que aparecen en más de una línea marcada (se sumarán al grabar)
  static Set<String> repetidos(List<LineaControlFarmacia> lineas) {
    final Set<String> vistos = <String>{};
    final Set<String> repes = <String>{};
    for (final LineaControlFarmacia l in lineas.where((LineaControlFarmacia l) => l.incluir && l.valida)) {
      if (!vistos.add(l.productoId!)) {
        repes.add(l.productoId!);
      }
    }
    return repes;
  }

  /// Líneas a grabar: solo las marcadas y completas; las de un mismo producto se suman
  /// (cantidades) y se juntan sus caducidades.
  List<LineaRevisionFarmaciaInput> aGrabar(List<LineaControlFarmacia> lineas) {
    final Map<String, LineaRevisionFarmaciaInput> porProducto = <String, LineaRevisionFarmaciaInput>{};
    for (final LineaControlFarmacia l in lineas.where((LineaControlFarmacia l) => l.incluir && l.valida)) {
      final LineaRevisionFarmaciaInput? previa = porProducto[l.productoId!];
      porProducto[l.productoId!] = previa == null
          ? LineaRevisionFarmaciaInput(
              productoId: l.productoId!,
              seccion: l.seccion,
              orden: l.orden,
              nombreHoja: l.nombreHoja,
              cantidad: l.cantidad!,
              caducidades: l.caducidades,
            )
          : LineaRevisionFarmaciaInput(
              productoId: previa.productoId,
              seccion: previa.seccion,
              orden: previa.orden,
              nombreHoja: previa.nombreHoja == l.nombreHoja
                  ? previa.nombreHoja
                  : '${previa.nombreHoja} + ${l.nombreHoja}',
              cantidad: previa.cantidad + l.cantidad!,
              caducidades: CaducidadFarmacia.ordenar(<DateTime>[...previa.caducidades, ...l.caducidades]),
            );
    }
    return porProducto.values.toList();
  }
}
