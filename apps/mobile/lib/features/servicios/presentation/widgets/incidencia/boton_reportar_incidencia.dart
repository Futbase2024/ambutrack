import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../cubit/incidencia_servicio_cubit.dart';
import 'reportar_incidencia_flow.dart';

/// Enlace rojo "Reportar incidencia" bajo el deslizador del detalle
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
      padding: const EdgeInsets.only(top: 4),
      child: TextButton.icon(
        onPressed: () => ReportarIncidenciaFlow.ejecutar(context, traslado: traslado, paciente: paciente),
        icon: const Icon(Icons.report_problem_outlined, size: 18),
        label: const Text('Reportar incidencia'),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.emergency,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}
