import 'package:equatable/equatable.dart';

import '../../tipos_ausencia/entities/tipo_ausencia_entity.dart';

/// Saldo anual de días de un trabajador para un motivo con cupo
///
/// Lo calcula la RPC `fn_saldos_ausencia` con el cómputo del motivo
/// (laborables: L-V sin festivos de la empresa; naturales: días seguidos).
class SaldoAusenciaEntity extends Equatable {
  const SaldoAusenciaEntity({
    required this.idTipoAusencia,
    required this.nombre,
    required this.esVacaciones,
    required this.diasTotales,
    required this.diasAprobados,
    required this.diasPendientes,
    required this.diasDisponibles,
    required this.ajustado,
    this.computoDias = ComputoDias.laborables,
  });

  final String idTipoAusencia;
  final String nombre;
  final bool esVacaciones;

  /// Cupo del año: ajuste del trabajador o, si no hay, el de la empresa
  final int diasTotales;
  final int diasAprobados;
  final int diasPendientes;

  /// Totales − (aprobados + pendientes). Puede ser negativo si se excede
  final int diasDisponibles;

  /// `true` si el cupo viene de un ajuste del trabajador para ese año
  final bool ajustado;

  /// Cómo se cuentan los días de este motivo
  final ComputoDias computoDias;

  @override
  List<Object?> get props => <Object?>[
        idTipoAusencia,
        nombre,
        esVacaciones,
        diasTotales,
        diasAprobados,
        diasPendientes,
        diasDisponibles,
        ajustado,
        computoDias,
      ];
}
