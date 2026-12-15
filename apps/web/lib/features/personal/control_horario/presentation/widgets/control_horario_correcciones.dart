import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/bloc/control_horario_bloc.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/bloc/control_horario_event.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/bloc/control_horario_state.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/detalle/jornada_detail_panel.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/dialogs/correccion_dialogs.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Correcciones auditadas desde la vista de control horario
mixin ControlHorarioCorrecciones<T extends StatefulWidget> on State<T> {
  bool _overlayAbierto = false;

  JornadaAcciones get accionesJornada => JornadaAcciones(onAnadir: _anadir, onAnular: _anular, onResolver: _resolver);

  UsuarioAccion? _usuario() {
    final AuthState s = context.read<AuthBloc>().state;
    if (s is! AuthAuthenticated) {
      return null;
    }
    final String nombre = (s.user.displayName ?? '').trim();
    return UsuarioAccion(id: s.user.uid, nombre: (nombre.isEmpty ? s.user.email : nombre).toUpperCase());
  }

  void _enviar(ControlHorarioEvent Function(UsuarioAccion u) evento) {
    final UsuarioAccion? u = _usuario();
    if (u == null) {
      return;
    }
    _overlayAbierto = true;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext _) =>
            const AppLoadingOverlay(message: 'Guardando corrección...', color: AppColors.secondary, icon: Icons.edit),
      ),
    );
    context.read<ControlHorarioBloc>().add(evento(u));
  }

  Future<void> _anadir(JornadaDia j, String tipo) async {
    final NuevoFichaje? f = await showAnadirFichajeDialog(context, j, tipo);
    if (f == null || !mounted) {
      return;
    }
    _enviar(
      (UsuarioAccion u) =>
          ControlHorarioFichajeAnadido(jornada: j, tipo: tipo, fechaHora: f.fechaHora, motivo: f.motivo, usuario: u),
    );
  }

  Future<void> _anular(JornadaDia j, RegistroHorarioEntity r) async {
    final String? motivo = await showMotivoDialog(
      context,
      titulo: 'Anular fichaje',
      descripcion:
          '${r.tipo.toUpperCase()} de las ${JornadaFormato.hora(r.fechaHora.toLocal())} · '
          '${j.personal.nombreCompleto.toUpperCase()}. El fichaje no se borra: queda anulado y auditado.',
      confirmar: 'Anular',
      icono: Icons.block,
    );
    if (motivo == null || !mounted) {
      return;
    }
    _enviar((UsuarioAccion u) => ControlHorarioFichajeAnulado(jornada: j, registro: r, motivo: motivo, usuario: u));
  }

  Future<void> _resolver(JornadaDia j, IncidenciaJornada i, AccionControlHorario accion) async {
    final bool justificar = accion == AccionControlHorario.justificada;
    final String? motivo = await showMotivoDialog(
      context,
      titulo: justificar ? 'Justificar incidencia' : 'Descartar incidencia',
      descripcion: '${i.texto} · ${j.personal.nombreCompleto.toUpperCase()} · ${JornadaFormato.fechaCorta(j.fecha)}',
      confirmar: justificar ? 'Justificar' : 'Descartar',
      icono: justificar ? Icons.verified_outlined : Icons.do_not_disturb_on_outlined,
    );
    if (motivo == null || !mounted) {
      return;
    }
    _enviar(
      (UsuarioAccion u) =>
          ControlHorarioIncidenciaResuelta(jornada: j, tipo: i.tipo, accion: accion, motivo: motivo, usuario: u),
    );
  }

  /// Llamar desde el BlocListener de la vista
  void onOperacion(BuildContext context, ControlHorarioState state) {
    if (state.operacion != OperacionStatus.ok && state.operacion != OperacionStatus.error) {
      return;
    }
    if (_overlayAbierto) {
      Navigator.of(context, rootNavigator: true).pop();
      _overlayAbierto = false;
    }
    final bool ok = state.operacion == OperacionStatus.ok;
    showResultDialog(
      context: context,
      title: ok ? (state.operacionMensaje ?? 'Guardado') : 'No se pudo guardar la corrección',
      message: ok
          ? 'El cambio queda registrado en la auditoría de la jornada.'
          : 'Comprueba que tienes permisos de administración o jefatura de personal.',
      details: ok ? null : state.operacionMensaje,
      type: ok ? ResultType.success : ResultType.error,
    );
  }
}
