import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../cubit/its_vehiculo_cubit.dart';
import '../utils/its_formato.dart';
import 'its_intervalo_dialog.dart';

/// Situación actual de la ITS del vehículo y su intervalo de renovación (editable)
class ItsEstadoActualSeccion extends StatelessWidget {
  const ItsEstadoActualSeccion({super.key, required this.estado, required this.intervaloMeses});

  final ItsEstadoVehiculoEntity? estado;
  final int intervaloMeses;

  Future<void> _cambiarIntervalo(BuildContext context) async {
    final ItsVehiculoCubit cubit = context.read<ItsVehiculoCubit>();
    final int? meses = await pedirIntervaloIts(context, actual: intervaloMeses);
    if (meses == null || meses == intervaloMeses) {
      return;
    }
    final String? error = await cubit.actualizarIntervalo(meses);
    if (!context.mounted) {
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: error == null ? 'Intervalo actualizado' : 'No se ha podido cambiar',
      message: error ?? 'Las próximas ITS de este vehículo vencerán a los $meses meses.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ItsEstadoVehiculoEntity? e = estado;
    final ItsEstado situacion = e?.estado ?? ItsEstado.sinIts;
    final DateTime? vence = e?.fechaVencimiento;
    return JefaturaSeccion(
      titulo: 'Situación actual',
      icono: Icons.verified_outlined,
      color: colorEstadoIts(situacion),
      accion: IntrinsicWidth(
        child: AppBadgeEstado(estilo: estiloEstadoIts(situacion, dias: e?.diasRestantes)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (e?.fechaInspeccion != null)
            JefaturaDato(etiqueta: 'Última inspección', valor: formatoFechaIts.format(e!.fechaInspeccion!)),
          if (e?.resultado != null) JefaturaDato(etiqueta: 'Resultado', valor: e!.resultado!.etiqueta),
          if ((e?.entidadCertificadora ?? '').isNotEmpty)
            JefaturaDato(etiqueta: 'Entidad', valor: e!.entidadCertificadora!),
          JefaturaDato(etiqueta: 'Vencimiento', valor: vence == null ? '—' : formatoFechaIts.format(vence)),
          if ((e?.deficienciasPendientes ?? 0) > 0)
            JefaturaDato(etiqueta: 'Deficiencias', valor: '${e!.deficienciasPendientes} sin subsanar'),
          if (situacion.bloqueaAsignacion)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: JefaturaVacio('El vehículo no se puede asignar a servicios hasta registrar una ITS favorable.'),
            ),
          Row(
            children: <Widget>[
              Expanded(
                child: JefaturaDato(etiqueta: 'Renovación', valor: 'Cada $intervaloMeses meses'),
              ),
              TextButton(onPressed: () => _cambiarIntervalo(context), child: const Text('Cambiar')),
            ],
          ),
        ],
      ),
    );
  }
}
