import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/rf_solicitudes_cubit.dart';
import 'rf_hoja_comunes.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

/// Hoja "Servir solicitud": lote del almacén (FEFO preseleccionado), unidades y retirada del caducado
Future<void> mostrarServirSheet(BuildContext context, SolicitudReposicionEntity solicitud) {
  final RfSolicitudesCubit cubit = context.read<RfSolicitudesCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<RfSolicitudesCubit>.value(
      value: cubit,
      child: _ServirSheet(solicitud: solicitud),
    ),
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
        .read<RfSolicitudesCubit>()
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
    final String? error = await context.read<RfSolicitudesCubit>().servir(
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
    final String destino = widget.solicitud.matricula ?? 'el vehículo';
    await showProfessionalResultDialog(
      navigator.context,
      title: error == null ? 'Solicitud servida' : 'No se ha podido servir',
      message: error ?? 'Material enviado a $destino. Se ha avisado al técnico.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool procesando = context.select((RfSolicitudesCubit c) => c.state.procesando);
    final SolicitudReposicionEntity s = widget.solicitud;
    return RfHojaContenedor(
      scroll: true,
      children: <Widget>[
        RfHojaCabecera(
          titulo: 'Servir solicitud',
          subtitulo: '${(s.productoNombre ?? 'Material').toUpperCase()} · ${s.matricula ?? ''} · ${s.cantidad} uds',
        ),
        const SizedBox(height: 12),
        _LotesAlmacen(
          lotes: _lotes,
          elegido: _elegido,
          onElegir: (LoteAlmacenEntity l) => setState(() => _elegido = l),
        ),
        const SizedBox(height: 12),
        RfCantidadField(
          controller: _cantidad,
          enabled: !procesando,
          label: 'Unidades',
          helperText: _elegido == null ? null : 'Disponibles en el lote: ${_elegido!.disponible}',
          onChanged: (_) => setState(() {}),
        ),
        if (!_fefo) ...<Widget>[
          const SizedBox(height: 12),
          RfMotivoNoFefoField(controller: _motivo, enabled: !procesando, onChanged: (_) => setState(() {})),
        ],
        if (_hayCaducado)
          _RetirarCaducadoCheck(
            solicitud: s,
            value: _retirarCaducado,
            onChanged: procesando ? null : (bool? v) => setState(() => _retirarCaducado = v ?? true),
          ),
        const SizedBox(height: 16),
        RfHojaBotones(ocupado: procesando, etiqueta: 'Servir', altoMinimo: 48, onConfirmar: _valido ? _servir : null),
      ],
    );
  }
}

/// Lotes vigentes del almacén: cargando, sin stock o selector
class _LotesAlmacen extends StatelessWidget {
  const _LotesAlmacen({required this.lotes, required this.elegido, required this.onElegir});

  /// null mientras se cargan
  final List<LoteAlmacenEntity>? lotes;
  final LoteAlmacenEntity? elegido;
  final ValueChanged<LoteAlmacenEntity> onElegir;

  @override
  Widget build(BuildContext context) {
    final List<LoteAlmacenEntity>? l = lotes;
    if (l == null) {
      return const Center(
        child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
      );
    }
    if (l.isEmpty) {
      return Text(
        'No hay stock vigente de este material en el almacén.',
        style: AppTextStyles.body.copyWith(color: AppColors.error),
      );
    }
    return _SelectorLote(lotes: l, elegido: elegido, onElegir: onElegir);
  }
}

/// Casilla para dar de baja el lote caducado del vehículo al servir
class _RetirarCaducadoCheck extends StatelessWidget {
  const _RetirarCaducadoCheck({required this.solicitud, required this.value, required this.onChanged});

  final SolicitudReposicionEntity solicitud;
  final bool value;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      title: Text(
        'Retirar el lote caducado ${solicitud.loteVehiculo ?? ''} '
        '(${_fecha.format(solicitud.loteFechaCaducidad!)})',
        style: AppTextStyles.body,
      ),
      subtitle: const Text('Se da de baja como caducado al servir'),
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
