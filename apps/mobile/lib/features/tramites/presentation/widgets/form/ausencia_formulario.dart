import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../../core/widgets/forms/app_labeled_field.dart';
import '../../cubit/saldos_tramites_cubit.dart';
import 'ausencia_campos.dart';
import 'ausencia_form_datos.dart';
import '../../bloc/ausencias_event.dart';
import 'justificante_selector.dart';
import 'saldo_solicitud_resumen.dart';
import 'tipo_ausencia_selector.dart';
import 'tramite_form_seccion.dart';

export 'ausencia_form_datos.dart';

/// Campos del formulario de ausencia: tipo, fechas, duración, motivo y justificante
class AusenciaFormulario extends StatelessWidget {
  const AusenciaFormulario({
    super.key,
    required this.tipos,
    required this.cargandoTipos,
    required this.datos,
    required this.motivoController,
    required this.onChanged,
    this.enabled = true,
  });

  final List<TipoAusenciaEntity> tipos;
  final bool cargandoTipos;
  final AusenciaFormDatos datos;
  final TextEditingController motivoController;
  final ValueChanged<AusenciaFormDatos> onChanged;
  final bool enabled;

  Future<void> _elegirFecha(BuildContext context, {required bool esInicio}) async {
    final DateTime hoy = DateUtils.dateOnly(DateTime.now());
    final DateTime primera = esInicio ? hoy.subtract(const Duration(days: 30)) : (datos.inicio ?? hoy);
    final DateTime actual = (esInicio ? datos.inicio : datos.fin) ?? datos.inicio ?? hoy;
    final DateTime? elegida = await showDatePicker(
      context: context,
      initialDate: actual.isBefore(primera) ? primera : actual,
      firstDate: primera,
      lastDate: hoy.add(const Duration(days: 365)),
      locale: const Locale('es', 'ES'),
    );
    if (elegida == null) return;
    if (esInicio) {
      final DateTime? fin = datos.fin;
      final bool finAntes = fin != null && fin.isBefore(elegida);
      onChanged(datos.copyWith(inicio: elegida, fin: finAntes || fin == null ? elegida : fin));
    } else {
      onChanged(datos.copyWith(fin: elegida));
    }
  }

  Future<void> _elegirHora(BuildContext context, {required bool esInicio}) async {
    final TimeOfDay? hora = await showTimePicker(
      context: context,
      initialTime:
          (esInicio ? datos.horaInicio : datos.horaFin) ??
          (esInicio ? const TimeOfDay(hour: 9, minute: 0) : const TimeOfDay(hour: 14, minute: 0)),
    );
    if (hora == null) return;
    onChanged(esInicio ? datos.copyWith(horaInicio: hora) : datos.copyWith(horaFin: hora));
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? inicio = datos.inicio;
    final DateTime? fin = datos.finEfectivo;
    final TipoAusenciaEntity? tipo = datos.tipo;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        AppLabeledField(
          label: 'Tipo de ausencia',
          child: TipoAusenciaSelector(
            tipos: tipos,
            seleccionado: tipo,
            cargando: cargandoTipos,
            enabled: enabled,
            onChanged: (TipoAusenciaEntity t) => onChanged(datos.copyWith(tipo: t)),
          ),
        ),
        const SizedBox(height: 16),
        _Fechas(
          inicio: inicio,
          fin: fin,
          onInicio: enabled ? () => _elegirFecha(context, esInicio: true) : null,
          onFin: enabled && !datos.parcial ? () => _elegirFecha(context, esInicio: false) : null,
        ),
        const SizedBox(height: 16),
        AppLabeledField(
          label: 'Duración',
          child: DuracionSelector(
            parcial: datos.parcial,
            enabled: enabled,
            onChanged: (bool parcial) => onChanged(datos.copyWith(parcial: parcial)),
          ),
        ),
        if (datos.parcial) ...<Widget>[
          const SizedBox(height: 12),
          _Horas(
            datos: datos,
            onElegir: enabled ? (bool esInicio) => _elegirHora(context, esInicio: esInicio) : null,
          ),
        ],
        if (tipo != null && inicio != null && fin != null) _Saldo(tipo: tipo, datos: datos),
        const SizedBox(height: 16),
        _MotivoYJustificante(datos: datos, motivoController: motivoController, enabled: enabled, onChanged: onChanged),
      ],
    );
  }
}

/// Hora de inicio y fin para el horario parcial
class _Horas extends StatelessWidget {
  const _Horas({required this.datos, required this.onElegir});

  final AusenciaFormDatos datos;
  final ValueChanged<bool>? onElegir;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<bool>? elegir = onElegir;
    return Row(
      children: <Widget>[
        Expanded(
          child: SelectorCampo(
            label: 'Hora inicio',
            valor: datos.horaInicio?.format(context),
            placeholder: '--:--',
            icono: Icons.schedule_outlined,
            onTap: elegir == null ? null : () => elegir(true),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SelectorCampo(
            label: 'Hora fin',
            valor: datos.horaFin?.format(context),
            placeholder: '--:--',
            icono: Icons.schedule_outlined,
            onTap: elegir == null ? null : () => elegir(false),
          ),
        ),
      ],
    );
  }
}

/// Resumen con el saldo del motivo, solo si tiene cupo anual
class _Saldo extends StatelessWidget {
  const _Saldo({required this.tipo, required this.datos});

  final TipoAusenciaEntity tipo;
  final AusenciaFormDatos datos;

  @override
  Widget build(BuildContext context) {
    final SaldosTramitesState saldos = context.watch<SaldosTramitesCubit>().state;
    final SaldoAusenciaEntity? saldo = saldos.saldoDe(tipo.id);
    final DateTime? inicio = datos.inicio;
    final DateTime? fin = datos.finEfectivo;
    if (saldo == null || inicio == null || fin == null) return const SizedBox.shrink();
    final int dias = datos.parcial ? 1 : saldos.calendario.diasSegun(inicio, fin, tipo.computoDias);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SaldoSolicitudResumen(dias: dias, inicio: inicio, fin: fin, saldo: saldo, computo: tipo.computoDias),
    );
  }
}

/// Fecha de inicio y de fin, en dos columnas
class _Fechas extends StatelessWidget {
  const _Fechas({required this.inicio, required this.fin, required this.onInicio, required this.onFin});

  final DateTime? inicio;
  final DateTime? fin;
  final VoidCallback? onInicio;
  final VoidCallback? onFin;

  @override
  Widget build(BuildContext context) {
    final DateFormat formato = DateFormat('dd/MM/yyyy');
    final DateTime? i = inicio;
    final DateTime? f = fin;
    return Row(
      children: <Widget>[
        Expanded(
          child: SelectorCampo(
            label: 'Fecha inicio',
            valor: i == null ? null : formato.format(i),
            icono: Icons.calendar_today_outlined,
            onTap: onInicio,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SelectorCampo(
            label: 'Fecha fin',
            valor: f == null ? null : formato.format(f),
            icono: Icons.calendar_today_outlined,
            onTap: onFin,
          ),
        ),
      ],
    );
  }
}

/// Motivo (obligatorio) y justificante
class _MotivoYJustificante extends StatelessWidget {
  const _MotivoYJustificante({
    required this.datos,
    required this.motivoController,
    required this.enabled,
    required this.onChanged,
  });

  final AusenciaFormDatos datos;
  final TextEditingController motivoController;
  final bool enabled;
  final ValueChanged<AusenciaFormDatos> onChanged;

  @override
  Widget build(BuildContext context) {
    final bool obligatorio = datos.tipo?.requiereDocumento ?? false;
    return Column(
      children: <Widget>[
        AppLabeledField(
          label: 'Motivo',
          child: TramiteCampoTexto(
            controller: motivoController,
            hint: 'Explica brevemente el motivo de la ausencia...',
            enabled: enabled,
            validator: (String? v) => (v == null || v.trim().isEmpty) ? 'Indica el motivo de la ausencia' : null,
          ),
        ),
        const SizedBox(height: 16),
        AppLabeledField(
          label: obligatorio ? 'Justificante (obligatorio)' : 'Justificante (opcional)',
          child: JustificanteSelector(
            adjunto: datos.justificante,
            enabled: enabled,
            onChanged: (JustificanteAdjunto? j) =>
                onChanged(j == null ? datos.copyWith(quitarJustificante: true) : datos.copyWith(justificante: j)),
          ),
        ),
      ],
    );
  }
}
