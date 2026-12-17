import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/orden_reparacion_repository.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/mecanicos/asignar_mecanico_dialog.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/incidencia_vehiculo_repository.dart';
import 'package:flutter/material.dart';

/// Nombres de los mecánicos asignables por ID (para columna y ficha). Vacío si falla.
Future<Map<String, String>> cargarNombresMecanicos() async {
  try {
    final List<MecanicoTallerEntity> lista = await getIt<OrdenReparacionRepository>().getMecanicos();
    return <String, String>{for (final MecanicoTallerEntity m in lista) m.id: m.nombre};
  } catch (e) {
    debugPrint('⚠️ Averías: No se pudieron cargar los mecánicos: $e');
    return <String, String>{};
  }
}

/// Pide el mecánico y devuelve la avería con la asignación hecha (null si se cancela).
/// La BD avisa al mecánico al guardar `asignado_a`.
Future<IncidenciaVehiculoEntity?> asignarMecanicoAveria(BuildContext context, IncidenciaVehiculoEntity averia) async {
  final MecanicoTallerEntity? mecanico = await showAsignarMecanicoDialog(
    context,
    titulo: 'Asignar mecánico',
    subtitulo: averia.titulo,
    actualId: averia.asignadoA,
  );
  if (mecanico == null) {
    return null;
  }
  final DateTime ahora = DateTime.now();
  return averia.copyWith(asignadoA: mecanico.id, fechaAsignacion: ahora, updatedAt: ahora);
}

/// Vuelve a enviar el aviso de la avería (notificación + push) a los gestores de flota
Future<void> reenviarAvisoAveria(BuildContext context, IncidenciaVehiculoEntity incidencia) async {
  final bool? confirmed = await showSimpleConfirmationDialog(
    context: context,
    title: 'Reenviar aviso',
    message:
        'Se volverá a notificar la avería "${incidencia.titulo}" a los gestores de flota '
        '(también en el móvil).\n\n¿Quieres reenviar el aviso?',
    confirmText: 'Reenviar',
    icon: Icons.notifications_active_outlined,
    iconColor: AppColors.warning,
    confirmButtonColor: AppColors.warning,
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  try {
    final int avisados = await getIt<IncidenciaVehiculoRepository>().reenviarAviso(incidencia.id);
    if (!context.mounted) {
      return;
    }
    await showResultDialog(
      context: context,
      title: avisados > 0 ? 'Aviso reenviado' : 'Nadie a quien avisar',
      message: avisados > 0
          ? 'Se ha avisado a $avisados ${avisados == 1 ? 'gestor' : 'gestores'} de flota.'
          : 'No hay otros gestores de flota activos a los que enviar el aviso.',
      type: avisados > 0 ? ResultType.success : ResultType.warning,
    );
  } catch (e) {
    if (!context.mounted) {
      return;
    }
    await showResultDialog(
      context: context,
      title: 'No se pudo reenviar el aviso',
      message: 'Ha ocurrido un error al reenviar el aviso de la avería.',
      details: e.toString(),
      type: ResultType.error,
    );
  }
}
