import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:equatable/equatable.dart';

/// Cómo se lee cada día del calendario
enum ModoCobertura {
  global('Global'),
  franjas('Por franja');

  const ModoCobertura(this.etiqueta);

  final String etiqueta;
}

enum CoberturaStatus { inicial, cargando, listo, error }

/// Estado del BLoC de cobertura
class CoberturaState extends Equatable {
  const CoberturaState({
    this.status = CoberturaStatus.inicial,
    this.periodo,
    this.error,
    this.fechaSeleccionada,
    this.dotacionSeleccionada,
    this.modo = ModoCobertura.global,
    this.dotacionVista,
  });

  final CoberturaStatus status;

  /// Último cálculo; se mantiene mientras se recalcula para evitar parpadeos
  final CoberturaPeriodo? periodo;
  final String? error;

  /// Día seleccionado (panel de detalle / candidatos)
  final DateTime? fechaSeleccionada;

  /// Dotación seleccionada en la matriz de disponibilidad
  final String? dotacionSeleccionada;

  final ModoCobertura modo;

  /// Dotación que se pinta en el calendario (null = todas)
  final String? dotacionVista;

  bool get recargando => status == CoberturaStatus.cargando && periodo != null;

  CoberturaDia? get diaSeleccionado => fechaSeleccionada == null ? null : periodo?.dia(fechaSeleccionada!);

  CoberturaState copyWith({
    CoberturaStatus? status,
    CoberturaPeriodo? periodo,
    String? error,
    DateTime? Function()? fechaSeleccionada,
    String? Function()? dotacionSeleccionada,
    ModoCobertura? modo,
    String? Function()? dotacionVista,
  }) {
    return CoberturaState(
      status: status ?? this.status,
      periodo: periodo ?? this.periodo,
      error: error,
      fechaSeleccionada: fechaSeleccionada != null ? fechaSeleccionada() : this.fechaSeleccionada,
      dotacionSeleccionada: dotacionSeleccionada != null ? dotacionSeleccionada() : this.dotacionSeleccionada,
      modo: modo ?? this.modo,
      dotacionVista: dotacionVista != null ? dotacionVista() : this.dotacionVista,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        periodo,
        error,
        fechaSeleccionada,
        dotacionSeleccionada,
        modo,
        dotacionVista,
      ];
}
