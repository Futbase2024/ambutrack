import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/jm_solicitudes_cubit.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

/// Hoja "Servir solicitud": lote del almacén (FEFO preseleccionado), unidades y retirada del caducado
Future<void> mostrarServirSheet(BuildContext context, SolicitudReposicionEntity solicitud) {
  final JmSolicitudesCubit cubit = context.read<JmSolicitudesCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<JmSolicitudesCubit>.value(value: cubit, child: _ServirSheet(solicitud: solicitud)),
  );
}

/// true si [lote] caduca el mismo día (o antes) que el lote FEFO: no hace falta motivo
bool equivaleAFefo(LoteAlmacenEntity lote, List<LoteAlmacenEntity> lotes) {
  final LoteAlmacenEntity? fefo = lotes.where((LoteAlmacenEntity l) => l.esFefo).firstOrNull;
  return fefo == null || lote.esFefo || lote.fechaCaducidad == fefo.fechaCaducidad;
}

class _ServirSheet extends StatefulWidget {
  const _ServirSheet({required this.solicitud});

  final SolicitudReposicionEntity solicitud;

  @override
  State<_ServirSheet> createState() => _ServirSheetState();
}

class _ServirSheetState extends State<_ServirSheet> {
  late final TextEditingController _cantidad = TextEditingController(text: '${widget.solicitud.cantidad}');
  final TextEditingController _motivo = TextEditingController();
  List<LoteAlmacenEntity>? _lotes;
  LoteAlmacenEntity? _elegido;
  bool _retirarCaducado = true;

  bool get _hayCaducado {
    final DateTime? f = widget.solicitud.loteFechaCaducidad;
    return widget.solicitud.loteVehiculoId != null && f != null && f.isBefore(DateUtils.dateOnly(DateTime.now()));
  }

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final List<LoteAlmacenEntity> lotes = await context
        .read<JmSolicitudesCubit>()
        .lotesAlmacen(widget.solicitud.productoId)
        .catchError((Object _) => <LoteAlmacenEntity>[]);
    if (!mounted) {
      return;
    }
    final List<LoteAlmacenEntity> validos = lotes.where((LoteAlmacenEntity l) => !l.caducado).toList();
    setState(() {
      _lotes = validos;
      _elegido = validos.where((LoteAlmacenEntity l) => l.esFefo).firstOrNull ?? validos.firstOrNull;
    });
  }

  @override
  void dispose() {
    _cantidad.dispose();
    _motivo.dispose();
    super.dispose();
  }

  bool get _fefo => _elegido == null || equivaleAFefo(_elegido!, _lotes ?? const <LoteAlmacenEntity>[]);

  bool get _valido {
    final int c = int.tryParse(_cantidad.text) ?? 0;
    final LoteAlmacenEntity? l = _elegido;
    return l != null && c > 0 && c <= l.disponible && (_fefo || _motivo.text.trim().isNotEmpty);
  }

  Future<void> _servir() async {
    final NavigatorState navigator = Navigator.of(context);
    final String motivo = _motivo.text.trim();
    final String? error = await context.read<JmSolicitudesCubit>().servir(
      solicitud: widget.solicitud,
      lote: _elegido!,
      cantidad: int.parse(_cantidad.text),
      motivoNoFefo: _fefo || motivo.isEmpty ? null : motivo,
      retirarCaducado: _hayCaducado && _retirarCaducado,
    );
    if (!mounted) {
      return;
    }
    if (error == null) {
      navigator.pop();
    }
    await showProfessionalResultDialog(
      navigator.context,
      title: error == null ? 'Solicitud servida' : 'No se ha podido servir',
      message:
          error ?? 'Material enviado a ${widget.solicitud.matricula ?? 'el vehículo'}. Se ha avisado al técnico.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool procesando = context.select((JmSolicitudesCubit c) => c.state.procesando);
    final List<LoteAlmacenEntity>? lotes = _lotes;
    final SolicitudReposicionEntity s = widget.solicitud;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('Servir solicitud', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
              Text(
                '${(s.productoNombre ?? 'Material').toUpperCase()} · ${s.matricula ?? ''} · ${s.cantidad} uds',
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
              const SizedBox(height: 12),
              if (lotes == null)
                const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
              else if (lotes.isEmpty)
                Text(
                  'No hay stock vigente de este material en el almacén.',
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                )
              else
                _SelectorLote(
                  lotes: lotes,
                  elegido: _elegido,
                  onElegir: (LoteAlmacenEntity l) => setState(() => _elegido = l),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _cantidad,
                enabled: !procesando,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Unidades',
                  helperText: _elegido == null ? null : 'Disponibles en el lote: ${_elegido!.disponible}',
                  border: const OutlineInputBorder(),
                ),
              ),
              if (!_fefo) ...<Widget>[
                const SizedBox(height: 12),
                TextField(
                  controller: _motivo,
                  enabled: !procesando,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Motivo para no usar el lote que antes caduca',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              if (_hayCaducado)
                CheckboxListTile(
                  value: _retirarCaducado,
                  onChanged: procesando ? null : (bool? v) => setState(() => _retirarCaducado = v ?? true),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Retirar el lote caducado ${s.loteVehiculo ?? ''} '
                    '(${_fecha.format(s.loteFechaCaducidad!)})',
                    style: AppTextStyles.body,
                  ),
                  subtitle: const Text('Se da de baja como caducado al servir'),
                ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: procesando ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: procesando || !_valido ? null : _servir,
                      icon: const Icon(Icons.local_shipping_outlined),
                      label: const Text('Servir'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _textoCaducidad(DateTime? f) => f == null ? 'Sin caducidad' : 'Caduca ${_fecha.format(f)}';

/// Lista de lotes del almacén; el FEFO lleva la marca "Caduca antes"
class _SelectorLote extends StatelessWidget {
  const _SelectorLote({required this.lotes, required this.elegido, required this.onElegir});

  final List<LoteAlmacenEntity> lotes;
  final LoteAlmacenEntity? elegido;
  final ValueChanged<LoteAlmacenEntity> onElegir;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<String>(
      groupValue: elegido?.stockId,
      onChanged: (String? id) => onElegir(lotes.firstWhere((LoteAlmacenEntity l) => l.stockId == id)),
      child: Column(
        children: <Widget>[
          for (final LoteAlmacenEntity l in lotes)
            RadioListTile<String>(
              value: l.stockId,
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${l.lote ?? 'Sin lote'}${l.esFefo ? ' · Caduca antes' : ''}',
                style: AppTextStyles.body.copyWith(
                  color: l.esFefo ? AppColors.success : AppColors.onSurface,
                  fontWeight: l.esFefo ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              subtitle: Text(
                '${l.disponible} uds · ${_textoCaducidad(l.fechaCaducidad)}'
                '${l.almacenNombre == null ? '' : ' · ${l.almacenNombre}'}',
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ),
        ],
      ),
    );
  }
}
