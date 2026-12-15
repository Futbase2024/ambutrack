import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/repeticion/repetir_turno_campos.dart';
import 'package:material_ui/material_ui.dart';

/// Pide cómo repetir [turno]: periodo, días de la semana y festivos.
/// Devuelve null si se cancela.
Future<OpcionesRepeticion?> showRepetirTurnoDialog({required BuildContext context, required TurnoEntity turno}) {
  return showDialog<OpcionesRepeticion>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _RepetirTurnoDialog(turno: turno),
  );
}

class _RepetirTurnoDialog extends StatefulWidget {
  const _RepetirTurnoDialog({required this.turno});

  final TurnoEntity turno;

  @override
  State<_RepetirTurnoDialog> createState() => _RepetirTurnoDialogState();
}

class _RepetirTurnoDialogState extends State<_RepetirTurnoDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late OpcionesRepeticion _opciones;

  @override
  void initState() {
    super.initState();
    _opciones = OpcionesRepeticion.porDefecto(widget.turno, DateTime.now());
  }

  void _cambiar({DateTime? desde, DateTime? hasta, Set<int>? dias, bool? festivos}) {
    setState(() {
      _opciones = OpcionesRepeticion(
        desde: desde ?? _opciones.desde,
        hasta: hasta ?? _opciones.hasta,
        diasSemana: dias ?? _opciones.diasSemana,
        saltarFestivos: festivos ?? _opciones.saltarFestivos,
      );
    });
  }

  void _continuar() {
    if ((_formKey.currentState?.validate() ?? false) && _opciones.error == null) {
      Navigator.of(context).pop(_opciones);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TurnoEntity t = widget.turno;
    final String? error = _opciones.error;
    return GestionFormDialog(
      title: 'Repetir turno',
      subtitle: '${t.nombrePersonal} · ${t.horaInicio} - ${t.horaFin}',
      icon: Icons.event_repeat,
      size: GestionFormSize.small,
      formKey: _formKey,
      saveLabel: 'Continuar',
      onSave: _continuar,
      children: <Widget>[
        const GestionFormSection(title: 'Periodo', first: true),
        GestionFormRow(
          label: 'Rápido',
          child: RepetirTurnoPresets(
            origen: t,
            opciones: _opciones,
            onElegir: (DateTime desde, DateTime hasta) => _cambiar(desde: desde, hasta: hasta),
          ),
        ),
        GestionFormRow(
          label: 'Desde',
          required: true,
          child: GestionDateField(
            key: ValueKey<DateTime>(_opciones.desde),
            value: _opciones.desde,
            required: true,
            onChanged: (DateTime? d) => d == null ? null : _cambiar(desde: d),
          ),
        ),
        GestionFormRow(
          label: 'Hasta',
          required: true,
          child: GestionDateField(
            key: ValueKey<DateTime>(_opciones.hasta),
            value: _opciones.hasta,
            required: true,
            onChanged: (DateTime? d) => d == null ? null : _cambiar(hasta: d),
          ),
        ),
        const GestionFormSection(title: 'Días'),
        GestionFormRow(
          label: 'Repetir los',
          child: RepetirTurnoDiasSemana(
            seleccionados: _opciones.diasSemana,
            onChanged: (Set<int> dias) => _cambiar(dias: dias),
          ),
        ),
        GestionFormRow(
          label: 'Festivos',
          child: GestionCheckField(
            value: _opciones.saltarFestivos,
            text: 'Saltar festivos',
            onChanged: (bool v) => _cambiar(festivos: v),
          ),
        ),
        if (error != null) RepetirTurnoError(texto: error) else const RepetirTurnoNota(),
      ],
    );
  }
}

/// Aviso del motivo por el que no se puede continuar
class RepetirTurnoError extends StatelessWidget {
  const RepetirTurnoError({required this.texto, super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return _Aviso(icono: Icons.error_outline, color: AppColors.error, texto: texto);
  }
}

/// Recordatorio de qué días se saltan siempre
class RepetirTurnoNota extends StatelessWidget {
  const RepetirTurnoNota({super.key});

  @override
  Widget build(BuildContext context) {
    return const _Aviso(
      icono: Icons.info_outline,
      color: AppColors.info,
      texto: 'Siempre se saltan los días en que ya tiene turno o está de ausencia o vacaciones. '
          'Antes de crear nada verás un resumen.',
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.color, required this.texto});

  final IconData icono;
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icono, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: const TextStyle(fontSize: 12, color: AppColors.gray700))),
        ],
      ),
    );
  }
}
