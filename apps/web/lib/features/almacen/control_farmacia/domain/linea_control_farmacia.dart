import 'package:equatable/equatable.dart';

/// Situación de una línea en la revisión antes de grabar
enum EstadoLineaControl {
  /// Falta elegir el producto del catálogo
  sinProducto,

  /// Falta la cantidad contada
  sinCantidad,

  /// La IA tuvo dudas (lectura o emparejamiento)
  dudosa,

  /// Lista para grabar
  correcta,
}

/// Línea editable de una revisión de farmacia (una fila de la hoja)
class LineaControlFarmacia extends Equatable {
  const LineaControlFarmacia({
    required this.indice,
    required this.seccion,
    required this.orden,
    required this.nombreHoja,
    this.productoId,
    this.productoNombre,
    this.cantidad,
    this.caducidades = const <DateTime>[],
    this.cantidadActual,
    this.dudosa = false,
    this.incluir = true,
  });

  final int indice;
  final String seccion;
  final int orden;

  /// Nombre tal como aparece en la hoja
  final String nombreHoja;
  final String? productoId;
  final String? productoNombre;

  /// Unidades contadas (null si no se leyó)
  final int? cantidad;

  /// Caducidades, de la más cercana a la más lejana
  final List<DateTime> caducidades;

  /// Unidades que hay ahora en el almacén (null si el producto aún no está en la hoja)
  final int? cantidadActual;
  final bool dudosa;
  final bool incluir;

  EstadoLineaControl get estado {
    if (productoId == null) {
      return EstadoLineaControl.sinProducto;
    }
    if (cantidad == null) {
      return EstadoLineaControl.sinCantidad;
    }
    return dudosa ? EstadoLineaControl.dudosa : EstadoLineaControl.correcta;
  }

  /// Se puede grabar (tiene producto y cantidad)
  bool get valida => productoId != null && cantidad != null;

  bool get esFalta => cantidad == 0;

  /// La cantidad cambia respecto al almacén
  bool get cambia => cantidadActual != null && cantidad != null && cantidadActual != cantidad;

  LineaControlFarmacia copyWith({
    String? productoId,
    String? productoNombre,
    int? cantidad,
    bool borrarCantidad = false,
    List<DateTime>? caducidades,
    int? cantidadActual,
    bool? dudosa,
    bool? incluir,
  }) {
    return LineaControlFarmacia(
      indice: indice,
      seccion: seccion,
      orden: orden,
      nombreHoja: nombreHoja,
      productoId: productoId ?? this.productoId,
      productoNombre: productoNombre ?? this.productoNombre,
      cantidad: borrarCantidad ? null : (cantidad ?? this.cantidad),
      caducidades: caducidades ?? this.caducidades,
      cantidadActual: cantidadActual ?? this.cantidadActual,
      dudosa: dudosa ?? this.dudosa,
      incluir: incluir ?? this.incluir,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    indice,
    seccion,
    orden,
    nombreHoja,
    productoId,
    productoNombre,
    cantidad,
    caducidades,
    cantidadActual,
    dudosa,
    incluir,
  ];
}
