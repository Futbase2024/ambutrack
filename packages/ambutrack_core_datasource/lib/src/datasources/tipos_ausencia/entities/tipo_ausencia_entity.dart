import 'package:equatable/equatable.dart';

/// Cómo se cuentan los días de un motivo
enum ComputoDias {
  /// Lunes a viernes sin festivos de la empresa
  laborables('laborables'),

  /// Todos los días seguidos, incluidos fines de semana y festivos
  naturales('naturales');

  const ComputoDias(this.valor);

  /// Valor en BD (`tipos_ausencia.computo_dias`)
  final String valor;

  static ComputoDias fromValor(String? valor) =>
      valor == ComputoDias.naturales.valor ? ComputoDias.naturales : ComputoDias.laborables;

  bool get esNaturales => this == ComputoDias.naturales;

  /// 'día laborable' / 'días naturales'...
  String etiquetaDias(int dias) {
    final String unidad = dias == 1 ? 'día' : 'días';
    final String tipo = esNaturales ? (dias == 1 ? 'natural' : 'naturales') : (dias == 1 ? 'laborable' : 'laborables');
    return '$unidad $tipo';
  }
}

/// Entidad de dominio para Tipo de Ausencia
class TipoAusenciaEntity extends Equatable {
  const TipoAusenciaEntity({
    required this.id,
    required this.nombre,
    this.descripcion,
    required this.requiereAprobacion,
    required this.requiereDocumento,
    required this.color,
    this.diasAnuales,
    this.computoDias = ComputoDias.laborables,
    required this.activo,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String nombre;
  final String? descripcion;
  final bool requiereAprobacion;
  final bool requiereDocumento;
  final String color;

  /// Días al año por defecto (convenio). `null` = sin límite
  final int? diasAnuales;

  /// Si los días del motivo se cuentan laborables o naturales
  final ComputoDias computoDias;
  final bool activo;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
        id,
        nombre,
        descripcion,
        requiereAprobacion,
        requiereDocumento,
        color,
        diasAnuales,
        computoDias,
        activo,
        createdAt,
        updatedAt,
      ];

  TipoAusenciaEntity copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    bool? requiereAprobacion,
    bool? requiereDocumento,
    String? color,
    int? diasAnuales,
    bool limpiarDiasAnuales = false,
    ComputoDias? computoDias,
    bool? activo,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TipoAusenciaEntity(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      requiereAprobacion: requiereAprobacion ?? this.requiereAprobacion,
      requiereDocumento: requiereDocumento ?? this.requiereDocumento,
      color: color ?? this.color,
      diasAnuales: limpiarDiasAnuales ? null : (diasAnuales ?? this.diasAnuales),
      computoDias: computoDias ?? this.computoDias,
      activo: activo ?? this.activo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
