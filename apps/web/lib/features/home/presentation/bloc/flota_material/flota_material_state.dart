import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Recuento de la ITS de la flota para el dashboard
class ItsResumenDashboard extends Equatable {
  const ItsResumenDashboard({this.caducadas = 0, this.criticas = 0, this.proximas = 0, this.sinIts = 0});

  /// Agrupa los vehículos por estado de su ITS
  factory ItsResumenDashboard.desde(List<ItsEstadoVehiculoEntity> flota) {
    int contar(Set<ItsEstado> estados) => flota.where((ItsEstadoVehiculoEntity e) => estados.contains(e.estado)).length;
    return ItsResumenDashboard(
      caducadas: contar(<ItsEstado>{ItsEstado.caducada, ItsEstado.desfavorable}),
      criticas: contar(<ItsEstado>{ItsEstado.critica}),
      proximas: contar(<ItsEstado>{ItsEstado.proxima}),
      sinIts: contar(<ItsEstado>{ItsEstado.sinIts}),
    );
  }

  /// Caducada o con resultado desfavorable (vehículo no asignable)
  final int caducadas;

  /// Vence en ≤ 7 días
  final int criticas;

  /// Vence en ≤ 30 días
  final int proximas;

  /// Sin ninguna ITS registrada
  final int sinIts;

  /// Vehículos que requieren atención (bloqueados o a punto de caducar)
  int get urgentes => caducadas + criticas;

  @override
  List<Object?> get props => <Object?>[caducadas, criticas, proximas, sinIts];
}

/// Datos de las tarjetas de ITS y solicitudes de reposición del dashboard.
///
/// Un campo a null significa "aún no cargado"; [errorIts] / [errorSolicitudes]
/// indican que su carga falló (la tarjeta muestra "—").
class FlotaMaterialState extends Equatable {
  const FlotaMaterialState({
    this.its,
    this.solicitudesPendientes,
    this.errorIts = false,
    this.errorSolicitudes = false,
  });

  final ItsResumenDashboard? its;
  final int? solicitudesPendientes;
  final bool errorIts;
  final bool errorSolicitudes;

  @override
  List<Object?> get props => <Object?>[its, solicitudesPendientes, errorIts, errorSolicitudes];
}
