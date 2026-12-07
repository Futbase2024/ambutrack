import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../cubit/incidencia_servicio_cubit.dart';
import 'reportar_incidencia_flow.dart';

/// Botón secundario "Reportar incidencia" bajo el deslizador del detalle
///
/// Solo antes de recoger al paciente y si no hay ya una incidencia pendiente.
class BotonReportarIncidencia extends StatelessWidget {
  const BotonReportarIncidencia({required this.traslado, this.paciente, super.key});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  static const Set<EstadoTraslado> _estados = <EstadoTraslado>{
    EstadoTraslado.enviado,
    EstadoTraslado.recibido,
    EstadoTraslado.recibidoConductor,
    EstadoTraslado.enOrigen,
  };

  static bool disponiblePara(TrasladoEntity t) {
    final EstadoTraslado? e = EstadoTraslado.fromValue(t.estado);
    return e != null && _estados.contains(e);
  }

  @override
  Widget build(BuildContext context) {
    final bool hayIncidencia =
        context.select((IncidenciaServicioCubit c) => c.state.hayIncidencia);
    if (hayIncidencia || !disponiblePara(traslado)) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => ReportarIncidenciaFlow.ejecutar(context, traslado: traslado, paciente: paciente),
          icon: const Icon(Icons.warning_amber_rounded),
          label: const Text('Reportar incidencia'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.warning,
            side: const BorderSide(color: AppColors.warning),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
    );
  }
}
