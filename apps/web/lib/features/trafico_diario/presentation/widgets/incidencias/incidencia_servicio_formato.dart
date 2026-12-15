import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Textos, colores e iconos de las incidencias de servicio
class IncidenciaServicioFormato {
  const IncidenciaServicioFormato._();

  static String hora(DateTime d) => '${_dos(d.hour)}:${_dos(d.minute)}';

  static String fechaHora(DateTime d) => '${_dos(d.day)}/${_dos(d.month)} ${hora(d)}';

  static String haceMinutos(DateTime d) {
    final int min = DateTime.now().difference(d).inMinutes;
    if (min < 1) {
      return 'ahora';
    }
    if (min < 60) {
      return 'hace $min min';
    }
    return 'hace ${min ~/ 60} h ${min % 60} min';
  }

  /// "JUAN PÉREZ · Ida 10:00"
  static String resumenTraslado(IncidenciaTrasladoResumen? t) {
    if (t == null) {
      return 'Traslado';
    }
    final String? tt = t.tipoTraslado;
    final String tipo = tt == null || tt.isEmpty ? '' : '${tt[0].toUpperCase()}${tt.substring(1)}';
    return <String>[
      t.pacienteNombre ?? 'PACIENTE',
      <String>[tipo, t.horaProgramada ?? ''].where((String s) => s.isNotEmpty).join(' '),
    ].where((String s) => s.isNotEmpty).join(' · ');
  }

  static Color colorEstado(EstadoIncidenciaTraslado e) {
    switch (e) {
      case EstadoIncidenciaTraslado.abierta:
        return AppColors.error;
      case EstadoIncidenciaTraslado.atendida:
        return AppColors.warning;
      case EstadoIncidenciaTraslado.resuelta:
        return AppColors.success;
    }
  }

  static IconData icono(ResolucionIncidenciaTraslado r) {
    switch (r) {
      case ResolucionIncidenciaTraslado.esperar:
        return Icons.timer_outlined;
      case ResolucionIncidenciaTraslado.continuar:
        return Icons.play_arrow_rounded;
      case ResolucionIncidenciaTraslado.reprogramado:
        return Icons.schedule;
      case ResolucionIncidenciaTraslado.desasignado:
        return Icons.person_remove_outlined;
      case ResolucionIncidenciaTraslado.anulado:
        return Icons.cancel_outlined;
      case ResolucionIncidenciaTraslado.noRealizado:
        return Icons.block;
      case ResolucionIncidenciaTraslado.localizadoPorConductor:
        return Icons.person_pin_circle_outlined;
      case ResolucionIncidenciaTraslado.errorRegistro:
        return Icons.do_not_disturb_on_outlined;
      case ResolucionIncidenciaTraslado.revertida:
        return Icons.undo_rounded;
    }
  }

  static Color color(ResolucionIncidenciaTraslado r) {
    switch (r) {
      case ResolucionIncidenciaTraslado.esperar:
        return AppColors.warning;
      case ResolucionIncidenciaTraslado.continuar:
      case ResolucionIncidenciaTraslado.localizadoPorConductor:
        return AppColors.success;
      case ResolucionIncidenciaTraslado.reprogramado:
        return AppColors.info;
      case ResolucionIncidenciaTraslado.desasignado:
        return AppColors.secondaryLight;
      case ResolucionIncidenciaTraslado.anulado:
      case ResolucionIncidenciaTraslado.noRealizado:
        return AppColors.error;
      case ResolucionIncidenciaTraslado.errorRegistro:
        return AppColors.gray500;
      case ResolucionIncidenciaTraslado.revertida:
        return AppColors.info;
    }
  }

  /// Explicación de qué hará cada opción
  static String descripcion(ResolucionIncidenciaTraslado r) {
    switch (r) {
      case ResolucionIncidenciaTraslado.esperar:
        return 'No cambia el traslado. Avisa al conductor (indica cuánto debe esperar).';
      case ResolucionIncidenciaTraslado.continuar:
        return 'Paciente localizado por coordinación: el conductor sigue con el servicio.';
      case ResolucionIncidenciaTraslado.reprogramado:
        return 'Cambia la hora programada del traslado.';
      case ResolucionIncidenciaTraslado.desasignado:
        return 'Quita conductor y vehículo: el traslado vuelve a pendiente.';
      case ResolucionIncidenciaTraslado.anulado:
        return 'El servicio no se debía hacer: estado cancelado.';
      case ResolucionIncidenciaTraslado.noRealizado:
        return 'Se acudió y no se pudo hacer: cuenta como no realizado.';
      case ResolucionIncidenciaTraslado.localizadoPorConductor:
        return 'El conductor localizó al paciente.';
      case ResolucionIncidenciaTraslado.errorRegistro:
        return 'Se registró por error: se cierra sin tocar el traslado.';
      case ResolucionIncidenciaTraslado.revertida:
        return 'Deshace la decisión anterior y deja la incidencia pendiente.';
    }
  }

  /// Mensaje al conductor que se propone al elegir una opción (editable)
  static String mensajeSugerido(ResolucionIncidenciaTraslado r, {String? nuevaHora}) {
    switch (r) {
      case ResolucionIncidenciaTraslado.esperar:
        return 'Espera 10 minutos más en el origen. Seguimos intentando contactar con el paciente.';
      case ResolucionIncidenciaTraslado.continuar:
        return 'Paciente localizado por coordinación. Continúa con el servicio.';
      case ResolucionIncidenciaTraslado.reprogramado:
        return nuevaHora == null
            ? 'El servicio se reprograma a otra hora.'
            : 'El servicio se reprograma a las $nuevaHora.';
      case ResolucionIncidenciaTraslado.desasignado:
        return 'Te desasignamos este servicio. Continúa con el siguiente.';
      case ResolucionIncidenciaTraslado.anulado:
        return 'Servicio anulado. Continúa con el siguiente.';
      case ResolucionIncidenciaTraslado.noRealizado:
        return 'Se marca como no realizado. Continúa con el siguiente.';
      case ResolucionIncidenciaTraslado.localizadoPorConductor:
        return 'Paciente localizado.';
      case ResolucionIncidenciaTraslado.errorRegistro:
        return 'Incidencia registrada por error. Sigue con el servicio con normalidad.';
      case ResolucionIncidenciaTraslado.revertida:
        return 'Coordinación ha revertido la decisión anterior.';
    }
  }

  static String _dos(int n) => n.toString().padLeft(2, '0');
}
