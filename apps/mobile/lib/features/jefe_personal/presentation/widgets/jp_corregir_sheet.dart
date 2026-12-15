import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import 'jp_formato.dart';

/// Datos de una corrección de jornada
typedef JpCorreccion = ({DateTime entrada, DateTime salida, String motivo});

/// Hoja "Corregir fichaje". Devuelve la corrección o null si se cancela.
Future<JpCorreccion?> pedirCorreccionFichaje(BuildContext context, FichajeJefaturaEntity fichaje) {
  final AuthState auth = context.read<AuthBloc>().state;
  final String corrector = auth is AuthAuthenticated
      ? JpFormato.mayus(auth.personal?.nombreCompleto ?? auth.user.nombreCompleto ?? '')
      : '';
  return showModalBottomSheet<JpCorreccion>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (BuildContext _) => _CorregirSheet(fichaje: fichaje, corrector: corrector),
  );
}

class _CorregirSheet extends StatefulWidget {
  const _CorregirSheet({required this.fichaje, required this.corrector});

  final FichajeJefaturaEntity fichaje;
  final String corrector;

  @override
  State<_CorregirSheet> createState() => _CorregirSheetState();
}

class _CorregirSheetState extends State<_CorregirSheet> {
  final TextEditingController _motivo = TextEditingController();
  late DateTime _entrada;
  late DateTime _salida;

  @override
  void initState() {
    super.initState();
    _entrada = widget.fichaje.inicioAt.toLocal();
    final DateTime ahora = DateTime.now();
    final DateTime? fin = widget.fichaje.finPrevisto?.toLocal();
    _salida = fin != null && fin.isBefore(ahora) && fin.isAfter(_entrada) ? fin : ahora;
  }

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  String? get _error {
    if (!_salida.isAfter(_entrada)) {
      return 'La salida debe ser posterior a la entrada';
    }
    if (_salida.isAfter(DateTime.now())) {
      return 'La salida no puede ser posterior a ahora';
    }
    if (_salida.difference(_entrada) > const Duration(hours: 24)) {
      return 'Una jornada no puede durar más de 24 horas';
    }
    return null;
  }

  bool get _valido => _error == null && _motivo.text.trim().length >= 3;

  @override
  Widget build(BuildContext context) {
    final String? error = _error;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const _Asa(),
              _Cabecera(nombre: JpFormato.mayus(widget.fichaje.personalNombre)),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _CampoHora(
                      etiqueta: 'Hora entrada',
                      valor: _entrada,
                      onCambiar: (DateTime d) => setState(() => _entrada = d),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CampoHora(
                      etiqueta: 'Hora salida',
                      valor: _salida,
                      onCambiar: (DateTime d) => setState(() => _salida = d),
                    ),
                  ),
                ],
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(error, style: AppTextStyles.caption.copyWith(color: AppColors.error)),
              ],
              const SizedBox(height: 16),
              Text('Motivo de la corrección *', style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
              const SizedBox(height: 4),
              TextField(
                controller: _motivo,
                minLines: 2,
                maxLines: 4,
                maxLength: 300,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Ej.: salida en urgencia sin poder fichar en base...',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.outline),
                  ),
                ),
              ),
              Text(
                'Quedará constancia de que ${widget.corrector.isEmpty ? 'tú' : widget.corrector} '
                'realizó esta corrección. El trabajador recibirá un aviso.',
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _valido
                    ? () => Navigator.of(context).pop((entrada: _entrada, salida: _salida, motivo: _motivo.text.trim()))
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Guardar corrección'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Asa extends StatelessWidget {
  const _Asa();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(color: AppColors.outline, borderRadius: BorderRadius.circular(2)),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.nombre});

  final String nombre;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Corregir fichaje', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
              Text(nombre, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Cerrar',
          icon: const Icon(Icons.close_rounded, color: AppColors.onSurfaceMuted),
        ),
      ],
    );
  }
}

/// Campo que muestra "dd/MM HH:mm" y abre selector de fecha y hora
class _CampoHora extends StatelessWidget {
  const _CampoHora({required this.etiqueta, required this.valor, required this.onCambiar});

  final String etiqueta;
  final DateTime valor;
  final ValueChanged<DateTime> onCambiar;

  Future<void> _elegir(BuildContext context) async {
    final DateTime ahora = DateTime.now();
    final DateTime? dia = await showDatePicker(
      context: context,
      initialDate: valor.isAfter(ahora) ? ahora : valor,
      firstDate: ahora.subtract(const Duration(days: 30)),
      lastDate: ahora,
    );
    if (dia == null || !context.mounted) {
      return;
    }
    final TimeOfDay? hora = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(valor));
    if (hora == null) {
      return;
    }
    onCambiar(DateTime(dia.year, dia.month, dia.day, hora.hour, hora.minute));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(etiqueta, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
        const SizedBox(height: 4),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: AppColors.outline),
          ),
          child: InkWell(
            onTap: () => _elegir(context),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              child: Text(
                JpFormato.diaHora(valor),
                style: AppTextStyles.subtitle.copyWith(
                  color: AppColors.onSurface,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
