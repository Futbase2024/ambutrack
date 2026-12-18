import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Presentación de [EstadoTraslado]: color, icono y flujo de estados
///
/// Fuente única para tarjeta, detalle y badge (antes había 3 copias distintas).
extension EstadoTrasladoUi on EstadoTraslado {
  /// Color del estado (definido en el core como hex)
  Color get color => Color(int.parse('FF${colorHex.replaceAll('#', '')}', radix: 16));

  IconData get icono {
    switch (this) {
      case EstadoTraslado.pendiente:
        return Icons.schedule;
      case EstadoTraslado.asignado:
        return Icons.assignment_ind;
      case EstadoTraslado.enviado:
        return Icons.send_outlined;
      case EstadoTraslado.recibido:
      case EstadoTraslado.recibidoConductor:
        return Icons.check_circle_outline;
      case EstadoTraslado.enOrigen:
        return Icons.location_on;
      case EstadoTraslado.saliendoOrigen:
        return Icons.drive_eta;
      case EstadoTraslado.enTransito:
        return Icons.local_shipping_outlined;
      case EstadoTraslado.enDestino:
        return Icons.place;
      case EstadoTraslado.finalizado:
        return Icons.check_circle;
      case EstadoTraslado.cancelado:
        return Icons.cancel;
      case EstadoTraslado.noRealizado:
        return Icons.block;
      case EstadoTraslado.suspendido:
        return Icons.pause_circle_outline;
      case EstadoTraslado.anulado:
        return Icons.cancel_outlined;
    }
  }

  /// Siguiente estado del flujo del técnico (null si no hay más acciones)
  EstadoTraslado? get siguiente {
    switch (this) {
      case EstadoTraslado.asignado:
      case EstadoTraslado.pendiente:
      case EstadoTraslado.enviado:
        // fromValue('recibido_conductor') devuelve recibidoConductor (no el alias)
        return EstadoTraslado.recibidoConductor;
      case EstadoTraslado.recibido:
      case EstadoTraslado.recibidoConductor:
        return EstadoTraslado.enOrigen;
      case EstadoTraslado.enOrigen:
        return EstadoTraslado.saliendoOrigen;
      case EstadoTraslado.saliendoOrigen:
      case EstadoTraslado.enTransito:
        return EstadoTraslado.enDestino;
      case EstadoTraslado.enDestino:
        return EstadoTraslado.finalizado;
      default:
        return null;
    }
  }

  /// Texto de la acción para pasar a este estado (verbo, para botones)
  String get accion {
    switch (this) {
      case EstadoTraslado.recibido:
      case EstadoTraslado.recibidoConductor:
        return 'Confirmar recepción';
      case EstadoTraslado.enOrigen:
        return 'Llegada a origen';
      case EstadoTraslado.saliendoOrigen:
        return 'Salida de origen';
      case EstadoTraslado.enTransito:
        return 'En tránsito';
      case EstadoTraslado.enDestino:
        return 'Llegada a destino';
      case EstadoTraslado.finalizado:
        return 'Finalizar traslado';
      default:
        return label;
    }
  }

  /// Versión corta de [accion] para deslizadores estrechos
  String get accionCorta {
    switch (this) {
      case EstadoTraslado.recibido:
      case EstadoTraslado.recibidoConductor:
        return 'Confirmar';
      case EstadoTraslado.enOrigen:
        return 'En origen';
      case EstadoTraslado.saliendoOrigen:
        return 'Salir';
      case EstadoTraslado.enDestino:
        return 'En destino';
      case EstadoTraslado.finalizado:
        return 'Finalizar';
      default:
        return accion;
    }
  }

  /// Pasos del flujo, para la barra de progreso del detalle
  static const List<EstadoTraslado> pasos = <EstadoTraslado>[
    EstadoTraslado.recibidoConductor,
    EstadoTraslado.enOrigen,
    EstadoTraslado.saliendoOrigen,
    EstadoTraslado.enDestino,
    EstadoTraslado.finalizado,
  ];

  /// Índice del paso alcanzado (-1 si aún no ha empezado)
  int get indicePaso {
    switch (this) {
      case EstadoTraslado.recibido:
      case EstadoTraslado.recibidoConductor:
        return 0;
      case EstadoTraslado.enOrigen:
        return 1;
      case EstadoTraslado.saliendoOrigen:
      case EstadoTraslado.enTransito:
        return 2;
      case EstadoTraslado.enDestino:
        return 3;
      case EstadoTraslado.finalizado:
        return 4;
      default:
        return -1;
    }
  }
}
