import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_extra_fields.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_fields.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_layout.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_style.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/solicitudes_reposicion_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

String _caducidad(DateTime? f) => f == null ? 'Sin caducidad' : 'Caduca ${_fecha.format(f)}';

/// Diálogo "Servir solicitud": lote del almacén (FEFO preseleccionado), unidades,
/// motivo si no se usa el lote que antes caduca y retirada del lote caducado
Future<void> mostrarServirReposicionDialog(BuildContext context, SolicitudReposicionEntity solicitud) {
  final SolicitudesReposicionCubit cubit = context.read<SolicitudesReposicionCubit>();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<SolicitudesReposicionCubit>.value(
      value: cubit,
      child: _ServirDialog(solicitud: solicitud),
    ),
  );
}

class _ServirDialog extends StatefulWidget {
  const _ServirDialog({required this.solicitud});

  final SolicitudReposicionEntity solicitud;

  @override
  State<_ServirDialog> createState() => _ServirDialogState();
}

class _ServirDialogState extends State<_ServirDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _cantidad = TextEditingController(text: '${widget.solicitud.cantidad}');
  final TextEditingController _motivo = TextEditingController();
  List<LoteAlmacenEntity>? _lotes;
  LoteAlmacenEntity? _elegido;
  bool _retirarCaducado = true;
  bool _guardando = false;

  bool get _hayCaducado {
    final DateTime? f = widget.solicitud.loteFechaCaducidad;
    return widget.solicitud.loteVehiculoId != null && f != null && f.isBefore(DateUtils.dateOnly(DateTime.now()));
  }

  /// Un lote que caduca el mismo día que el FEFO cuenta como FEFO (no pide motivo)
  bool get _esFefo {
    final LoteAlmacenEntity? l = _elegido;
    final LoteAlmacenEntity? fefo = _lotes?.where((LoteAlmacenEntity x) => x.esFefo).firstOrNull;
    return l == null || fefo == null || l.esFefo || l.fechaCaducidad == fefo.fechaCaducidad;
  }

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    List<LoteAlmacenEntity> lotes;
    try {
      lotes = await context.read<SolicitudesReposicionCubit>().lotesAlmacen(widget.solicitud.productoId);
    } catch (e) {
      debugPrint('❌ ServirReposicionDialog: $e');
      lotes = <LoteAlmacenEntity>[];
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _lotes = lotes;
      _elegido = lotes.where((LoteAlmacenEntity l) => l.esFefo).firstOrNull ?? lotes.firstOrNull;
    });
  }

  @override
  void dispose() {
    _cantidad.dispose();
    _motivo.dispose();
    super.dispose();
  }

  String? _validarCantidad(String? v) {
    final int c = int.tryParse(v ?? '') ?? 0;
    final int max = _elegido?.disponible ?? 0;
    if (c <= 0) {
      return 'Indica las unidades';
    }
    return c > max ? 'Solo hay $max uds en el lote' : null;
  }

  Future<void> _servir() async {
    final LoteAlmacenEntity? lote = _elegido;
    if (lote == null || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _guardando = true);
    final NavigatorState navigator = Navigator.of(context);
    final String? error = await context.read<SolicitudesReposicionCubit>().servir(
      solicitud: widget.solicitud,
      lote: lote,
      cantidad: int.parse(_cantidad.text),
      motivoNoFefo: _esFefo ? null : _motivo.text.trim(),
      retirarCaducado: _hayCaducado && _retirarCaducado,
    );
    if (!mounted) {
      return;
    }
    setState(() => _guardando = false);
    if (error == null) {
      navigator.pop();
    }
    await showResultDialog(
      context: navigator.context,
      title: error == null ? 'Solicitud servida' : 'No se ha podido servir',
      message: error ?? 'Material enviado a ${widget.solicitud.matricula ?? 'el vehículo'}. Se ha avisado al técnico.',
      type: error == null ? ResultType.success : ResultType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity s = widget.solicitud;
    final List<LoteAlmacenEntity>? lotes = _lotes;
    return GestionFormDialog(
      title: 'Servir solicitud',
      subtitle: '${(s.productoNombre ?? 'Material').toUpperCase()} · ${s.matricula ?? ''} · ${s.cantidad} uds',
      icon: Icons.local_shipping_outlined,
      size: GestionFormSize.small,
      formKey: _formKey,
      isSaving: _guardando,
      saveLabel: 'Servir',
      onSave: lotes == null || lotes.isEmpty ? () {} : _servir,
      children: <Widget>[
        GestionFormRow(
          label: 'Lote',
          required: true,
          multiline: true,
          child: _SelectorLote(
            lotes: lotes,
            elegido: _elegido,
            onElegir: (LoteAlmacenEntity l) => setState(() => _elegido = l),
          ),
        ),
        GestionFormRow(
          label: 'Unidades',
          required: true,
          child: GestionTextField(
            controller: _cantidad,
            enabled: !_guardando,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.end,
            validator: _validarCantidad,
          ),
        ),
        if (!_esFefo)
          GestionFormRow(
            label: 'Fuera de FEFO',
            required: true,
            child: GestionTextField(
              controller: _motivo,
              enabled: !_guardando,
              hint: 'Motivo para no usar el lote que antes caduca',
              validator: GestionFormStyle.requerido,
            ),
          ),
        if (_hayCaducado)
          GestionFormRow(
            label: 'Caducado',
            child: GestionCheckField(
              value: _retirarCaducado,
              enabled: !_guardando,
              onChanged: (bool v) => setState(() => _retirarCaducado = v),
              text: 'Retirar el lote ${s.loteVehiculo ?? ''} (${_fecha.format(s.loteFechaCaducidad!)}) como caducado',
            ),
          ),
      ],
    );
  }
}

/// Lotes vigentes del almacén; el FEFO va marcado como "Caduca antes"
class _SelectorLote extends StatelessWidget {
  const _SelectorLote({required this.lotes, required this.elegido, required this.onElegir});

  final List<LoteAlmacenEntity>? lotes;
  final LoteAlmacenEntity? elegido;
  final ValueChanged<LoteAlmacenEntity> onElegir;

  @override
  Widget build(BuildContext context) {
    final List<LoteAlmacenEntity>? lista = lotes;
    if (lista == null) {
      return const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator());
    }
    if (lista.isEmpty) {
      return Text(
        'No hay stock vigente de este material en el almacén.',
        style: GoogleFonts.inter(fontSize: 13, color: AppColors.error),
      );
    }
    return RadioGroup<String>(
      groupValue: elegido?.stockId,
      onChanged: (String? id) => onElegir(lista.firstWhere((LoteAlmacenEntity l) => l.stockId == id)),
      child: Column(
        children: <Widget>[
          for (final LoteAlmacenEntity l in lista)
            RadioListTile<String>(
              value: l.stockId,
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${l.lote ?? 'Sin lote'}${l.esFefo ? ' · Caduca antes' : ''}',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: l.esFefo ? AppColors.success : AppColors.onSurface,
                  fontWeight: l.esFefo ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              subtitle: Text(
                '${l.disponible} uds · ${_caducidad(l.fechaCaducidad)}'
                '${l.almacenNombre == null ? '' : ' · ${l.almacenNombre}'}',
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.onSurfaceMuted),
              ),
            ),
        ],
      ),
    );
  }
}
