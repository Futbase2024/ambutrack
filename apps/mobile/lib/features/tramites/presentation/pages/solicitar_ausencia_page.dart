import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/ausencias_bloc.dart';
import '../bloc/ausencias_event.dart';
import '../bloc/ausencias_state.dart';
import '../widgets/form/ausencia_formulario.dart';
import '../widgets/form/tipo_ausencia_selector.dart';
import '../widgets/form/tramite_boton_enviar.dart';

/// Solicitud de ausencia (asuntos propios, baja médica, permisos...)
class SolicitarAusenciaPage extends StatefulWidget {
  const SolicitarAusenciaPage({super.key, this.fecha});

  /// Día con el que se abre el formulario ya relleno (p. ej. desde Mi cuadrante)
  final DateTime? fecha;

  @override
  State<SolicitarAusenciaPage> createState() => _SolicitarAusenciaPageState();
}

class _SolicitarAusenciaPageState extends State<SolicitarAusenciaPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _motivoController = TextEditingController();

  /// Se guardan aparte para no perderlos mientras el bloc recarga
  List<TipoAusenciaEntity> _tipos = <TipoAusenciaEntity>[];
  late AusenciaFormDatos _datos = AusenciaFormDatos(inicio: widget.fecha, fin: widget.fecha);
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    final AusenciasBloc bloc = context.read<AusenciasBloc>();
    _actualizarTipos(bloc.state);
    bloc.add(const TiposAusenciaLoadRequested());
  }

  @override
  void dispose() {
    _motivoController.dispose();
    super.dispose();
  }

  void _actualizarTipos(AusenciasState state) {
    final List<TipoAusenciaEntity> tipos = switch (state) {
      AusenciasLoaded() => state.tiposAusencia,
      TiposAusenciaLoaded() => state.tipos,
      _ => const <TipoAusenciaEntity>[],
    };
    if (tipos.isNotEmpty) _tipos = TipoAusenciaSelector.seleccionables(tipos);
  }

  void _enviar() {
    final String? falta = _datos.validar();
    if (falta != null) {
      TramiteDialogos.faltaDato(context, falta);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final AuthState authState = context.read<AuthBloc>().state;
    final String? personalId = authState is AuthAuthenticated ? authState.personal?.id : null;
    if (personalId == null) {
      TramiteDialogos.error(context, 'No se pudo obtener la información de tu usuario. Vuelve a iniciar sesión.');
      return;
    }
    final (DateTime inicio, DateTime fin) = _datos.periodo!;
    setState(() => _enviando = true);
    context.read<AusenciasBloc>().add(
      AusenciaCreateRequested(
        AusenciaEntity(
          id: const Uuid().v4(),
          idPersonal: personalId,
          idTipoAusencia: _datos.tipo!.id,
          fechaInicio: inicio,
          fechaFin: fin,
          motivo: _motivoController.text.trim(),
          estado: EstadoAusencia.pendiente,
          activo: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        justificante: _datos.justificante,
      ),
    );
  }

  void _onEstado(BuildContext context, AusenciasState state) {
    setState(() {
      _actualizarTipos(state);
      if (state is AusenciaCreated || state is AusenciasError) _enviando = false;
    });
    if (state is AusenciaCreated) {
      TramiteDialogos.enviada(context, 'Tu solicitud de ausencia se ha enviado y está pendiente de aprobación.');
    } else if (state is AusenciasError) {
      TramiteDialogos.error(context, state.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AusenciasBloc, AusenciasState>(
      listener: _onEstado,
      builder: (BuildContext context, AusenciasState state) => Scaffold(
        backgroundColor: AppColors.surface,
        bottomNavigationBar: TramiteBotonEnviar(onPressed: _enviar, enviando: _enviando, color: AppColors.secondary),
        body: Column(
          children: <Widget>[
            const AppCabecera(titulo: 'Solicitar ausencia'),
            Expanded(
              child: SafeArea(
                top: false,
                bottom: false,
                child: Form(
                  key: _formKey,
                  child: AusenciaFormulario(
                    tipos: _tipos,
                    cargandoTipos: _tipos.isEmpty && state is! AusenciasError,
                    datos: _datos,
                    motivoController: _motivoController,
                    enabled: !_enviando,
                    onChanged: (AusenciaFormDatos d) => setState(() => _datos = d),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
