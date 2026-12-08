import 'package:equatable/equatable.dart';

/// Tipos de evento del historial del vehículo (en el orden de los chips).
enum TipoEventoHistorial {
  checklist('Checklist'),
  revision('Revisión'),
  itv('ITV'),
  averia('Avería'),
  reparacion('Reparación');

  const TipoEventoHistorial(this.etiqueta);

  final String etiqueta;
}

/// Un evento de la línea de tiempo del vehículo.
///
/// - [autor]: persona o taller (en mayúsculas); null si no se conoce.
/// - [checklistId]: solo en checklists, para abrir su detalle.
class EventoHistorial extends Equatable {
  const EventoHistorial({
    required this.tipo,
    required this.fecha,
    required this.titulo,
    required this.descripcion,
    this.autor,
    this.conHora = true,
    this.checklistId,
  });

  final TipoEventoHistorial tipo;
  final DateTime fecha;
  final String titulo;
  final String descripcion;
  final String? autor;

  /// false cuando el origen solo guarda el día (ITV y revisiones).
  final bool conHora;
  final String? checklistId;

  @override
  List<Object?> get props => <Object?>[tipo, fecha, titulo, descripcion, autor, conHora, checklistId];
}
