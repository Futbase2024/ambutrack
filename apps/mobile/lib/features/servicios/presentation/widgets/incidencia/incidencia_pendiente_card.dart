import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../cubit/incidencia_servicio_cubit.dart';
import 'reportar_incidencia_flow.dart';

/// Estado de la incidencia del traslado mientras coordinación la gestiona
///
/// - Sin conexión: "Pendiente de envío".
/// - Abierta: "Esperando respuesta · X min".
/// - Atendida: muestra la última respuesta de coordinación (p. ej. "espera 10 min").
/// - Acciones: "Editar" (mensaje/nota) y "Paciente localizado".
class IncidenciaPendienteCard extends StatelessWidget {
  const IncidenciaPendienteCard({required this.traslado, this.paciente, super.key});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<IncidenciaServicioCubit, IncidenciaServicioState>(
      builder: (BuildContext context, IncidenciaServicioState state) {
        if (!state.hayIncidencia) return const SizedBox.shrink();
        final IncidenciaTrasladoEntity? p = state.pendiente;
        // Refresco de los minutos transcurridos
        return StreamBuilder<int>(
          stream: Stream<int>.periodic(const Duration(seconds: 30), (int i) => i),
          builder: (BuildContext context, _) => _Contenido(
            mensaje: p?.mensaje ?? state.enCola!.mensaje,
            fecha: p?.fechaReporte ?? state.enCola!.fecha,
            incidencia: p,
            traslado: traslado,
            paciente: paciente,
          ),
        );
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.mensaje,
    required this.fecha,
    required this.incidencia,
    required this.traslado,
    required this.paciente,
  });

  final String mensaje;
  final DateTime fecha;
  final IncidenciaTrasladoEntity? incidencia;
  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  @override
  Widget build(BuildContext context) {
    final IncidenciaTrasladoEntity? inc = incidencia;
    final bool atendida = inc?.estado == EstadoIncidenciaTraslado.atendida;
    final int minutos = DateTime.now().difference(fecha).inMinutes;
    final Color color = atendida ? AppColors.info : AppColors.warning;
    final String titulo = inc == null
        ? 'Incidencia pendiente de envío (sin conexión)'
        : atendida
            ? 'Coordinación ha respondido'
            : 'Esperando respuesta de coordinación · $minutos min';
    final String? nota = inc?.notaConductor;

    return Container(
      margin: const EdgeInsets.fromLTRB(AppSizes.paddingMedium, AppSizes.paddingMedium, AppSizes.paddingMedium, 0),
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(atendida ? Icons.support_agent : Icons.hourglass_top, color: color),
              const SizedBox(width: 8),
              Expanded(child: Text(titulo, style: AppTextStyles.subtitle.copyWith(color: color))),
            ],
          ),
          const SizedBox(height: 8),
          Text('"$mensaje"', style: AppTextStyles.body),
          if (nota != null && nota.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Nota: $nota', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700)),
            ),
          if (inc != null && inc.actualizaciones.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Editada ${inc.actualizaciones.length} ${inc.actualizaciones.length == 1 ? 'vez' : 'veces'}',
                style: AppTextStyles.caption,
              ),
            ),
          if (atendida && (inc!.respuestaCoordinacion?.isNotEmpty ?? false)) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Coordinación: "${inc.respuestaCoordinacion}"',
              style: AppTextStyles.body.copyWith(color: AppColors.gray800),
            ),
          ],
          // Con el traslado cerrado ya no cabe editar ni "paciente localizado"
          if (inc != null && traslado.estaEnCurso) ...<Widget>[
            const SizedBox(height: 12),
            _Acciones(traslado: traslado, paciente: paciente),
          ],
        ],
      ),
    );
  }
}

/// "Editar" + "Paciente localizado"
class _Acciones extends StatelessWidget {
  const _Acciones({required this.traslado, required this.paciente});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => ReportarIncidenciaFlow.editar(context, traslado: traslado, paciente: paciente),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.warning,
              side: const BorderSide(color: AppColors.warning),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: forma,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: OutlinedButton.icon(
            onPressed: () => ReportarIncidenciaFlow.cerrar(context),
            icon: const Icon(Icons.person_pin_circle_outlined),
            label: const Text('Paciente localizado'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.success,
              side: const BorderSide(color: AppColors.success),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: forma,
            ),
          ),
        ),
      ],
    );
  }
}
