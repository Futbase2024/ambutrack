import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_datos.dart';
import 'package:equatable/equatable.dart';

enum PanelOperativoStatus { inicial, cargando, listo, error }

/// Estado del panel de control operativo del dashboard
class PanelOperativoState extends Equatable {
  const PanelOperativoState({
    this.status = PanelOperativoStatus.inicial,
    this.datos,
    this.error,
  });

  final PanelOperativoStatus status;

  /// Se conservan los últimos datos mientras se actualiza
  final PanelOperativoDatos? datos;
  final String? error;

  bool get cargando => status == PanelOperativoStatus.cargando;

  PanelOperativoState copyWith({
    PanelOperativoStatus? status,
    PanelOperativoDatos? datos,
    String? error,
  }) {
    return PanelOperativoState(
      status: status ?? this.status,
      datos: datos ?? this.datos,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[status, datos, error];
}
