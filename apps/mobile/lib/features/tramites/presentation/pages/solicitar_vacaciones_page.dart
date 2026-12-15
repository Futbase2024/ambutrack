import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/forms/app_labeled_field.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../domain/services/calendario_laboral.dart';
import '../bloc/vacaciones_bloc.dart';
import '../bloc/vacaciones_event.dart';
import '../bloc/vacaciones_state.dart';
import '../cubit/saldos_tramites_cubit.dart';
import '../widgets/form/calendario_rango.dart';
import '../widgets/form/saldo_solicitud_resumen.dart';
import '../widgets/form/tramite_boton_enviar.dart';
import '../widgets/form/tramite_form_seccion.dart';

/// Solicitud de vacaciones: calendario de rango, saldo y observaciones
class SolicitarVacacionesPage extends StatefulWidget {
  const SolicitarVacacionesPage({super.key});

  @override
  State<SolicitarVacacionesPage> createState() => _SolicitarVacacionesPageState();
}

class _SolicitarVacacionesPageState extends State<SolicitarVacacionesPage> {
  final TextEditingController _observacionesController = TextEditingController();

  DateTime? _fechaInicio;
  DateTime? _fechaFin;

  @override
  void dispose() {
    _observacionesController.dispose();
    super.dispose();
  }

  void _enviar(CalendarioLaboral calendario, ComputoDias computo) {
    final DateTime? inicio = _fechaInicio;
    final DateTime fin = _fechaFin ?? _fechaInicio ?? DateTime.now();
    if (inicio == null) {
      TramiteDialogos.faltaDato(context, 'Toca en el calendario el primer y el último día de tus vacaciones.');
      return;
    }
    final int dias = calendario.diasSegun(inicio, fin, computo);
    if (dias == 0) {
      TramiteDialogos.faltaDato(context, 'El periodo elegido no incluye ningún día laborable.');
      return;
    }
    final AuthState authState = context.read<AuthBloc>().state;
    final String? personalId = authState is AuthAuthenticated ? authState.personal?.id : null;
    if (personalId == null) {
      TramiteDialogos.error(context, 'No se pudo obtener la información de tu usuario. Vuelve a iniciar sesión.');
      return;
    }
    final String observaciones = _observacionesController.text.trim();
    context.read<VacacionesBloc>().add(
      VacacionesCreateRequested(
        VacacionesEntity(
          id: const Uuid().v4(),
          idPersonal: personalId,
          fechaInicio: inicio,
          fechaFin: fin,
          diasSolicitados: dias,
          estado: 'pendiente',
          observaciones: observaciones.isEmpty ? null : observaciones,
          fechaSolicitud: DateTime.now(),
          activo: true,
        ),
      ),
    );
  }

  void _onEstado(BuildContext context, VacacionesState state) {
    if (state is VacacionCreated) {
      TramiteDialogos.enviada(context, 'Tu solicitud de vacaciones se ha enviado y está pendiente de aprobación.');
    } else if (state is VacacionesError) {
      TramiteDialogos.error(context, state.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final SaldosTramitesState saldos = context.watch<SaldosTramitesCubit>().state;
    final CalendarioLaboral calendario = saldos.calendario;
    return BlocConsumer<VacacionesBloc, VacacionesState>(
      listener: _onEstado,
      builder: (BuildContext context, VacacionesState state) {
        final bool enviando = state is VacacionesLoading;
        final DateTime? inicio = _fechaInicio;
        final DateTime? fin = _fechaFin ?? _fechaInicio;
        return Scaffold(
          backgroundColor: AppColors.surface,
          bottomNavigationBar: TramiteBotonEnviar(
            onPressed: () => _enviar(calendario, saldos.computoVacaciones),
            enviando: enviando,
          ),
          body: Column(
            children: <Widget>[
              const AppCabecera(titulo: 'Solicitar vacaciones'),
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: <Widget>[
                      CalendarioRango(
                        inicio: _fechaInicio,
                        fin: _fechaFin,
                        calendario: calendario,
                        primeraFecha: DateUtils.dateOnly(DateTime.now()),
                        enabled: !enviando,
                        onChanged: (DateTime i, DateTime? f) => setState(() {
                          _fechaInicio = i;
                          _fechaFin = f;
                        }),
                      ),
                      if (inicio != null && fin != null) ...<Widget>[
                        const SizedBox(height: 16),
                        SaldoSolicitudResumen(
                          dias: calendario.diasSegun(inicio, fin, saldos.computoVacaciones),
                          inicio: inicio,
                          fin: fin,
                          saldo: saldos.vacaciones,
                          computo: saldos.computoVacaciones,
                        ),
                      ],
                      const SizedBox(height: 20),
                      AppLabeledField(
                        label: 'Observaciones (opcional)',
                        child: TramiteCampoTexto(
                          controller: _observacionesController,
                          hint: 'Comentarios para coordinación o RR. HH.',
                          enabled: !enviando,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
