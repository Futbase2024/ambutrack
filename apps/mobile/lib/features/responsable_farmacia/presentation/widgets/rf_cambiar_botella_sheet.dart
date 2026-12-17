import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../cubit/rf_vehiculo_cubit.dart';
import '../utils/rf_formato.dart';
import 'rf_hoja_stitch.dart';
import 'rf_preparar_linea.dart';

/// Hoja "Cambiar botella O₂": la vacía sale a recarga y entra una llena del almacén (nivel al 100 %)
Future<void> mostrarCambiarBotellaSheet(BuildContext context, {BotellaOxigenoEntity? inicial}) {
  final RfVehiculoCubit cubit = context.read<RfVehiculoCubit>();
  return mostrarHojaFarmacia<void>(
    context,
    builder: (_) => BlocProvider<RfVehiculoCubit>.value(value: cubit, child: _CambiarBotellaSheet(inicial: inicial)),
  );
}

class _CambiarBotellaSheet extends StatefulWidget {
  const _CambiarBotellaSheet({this.inicial});

  final BotellaOxigenoEntity? inicial;

  @override
  State<_CambiarBotellaSheet> createState() => _CambiarBotellaSheetState();
}

class _CambiarBotellaSheetState extends State<_CambiarBotellaSheet> {
  final TextEditingController _motivo = TextEditingController();
  late BotellaOxigenoEntity? _botella = widget.inicial ?? _masBaja(context.read<RfVehiculoCubit>().state.botellas);
  List<LoteAlmacenEntity>? _lotes;
  LoteAlmacenEntity? _llena;

  static BotellaOxigenoEntity? _masBaja(List<BotellaOxigenoEntity> botellas) {
    if (botellas.isEmpty) {
      return null;
    }
    return botellas.reduce(
      (BotellaOxigenoEntity a, BotellaOxigenoEntity b) => (a.nivelPct ?? 100) <= (b.nivelPct ?? 100) ? a : b,
    );
  }

  @override
  void initState() {
    super.initState();
    _cargarLotes();
  }

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _cargarLotes() async {
    final BotellaOxigenoEntity? b = _botella;
    setState(() => _lotes = null);
    if (b == null) {
      return;
    }
    final List<LoteAlmacenEntity> lotes = await context
        .read<RfVehiculoCubit>()
        .lotesAlmacen(b.productoId)
        .catchError((Object _) => <LoteAlmacenEntity>[]);
    if (mounted) {
      setState(() {
        _lotes = lotes.where((LoteAlmacenEntity l) => l.disponible > 0 && !l.caducado).toList();
        _llena = _lotes!.where((LoteAlmacenEntity l) => l.esFefo).firstOrNull ?? _lotes!.firstOrNull;
      });
    }
  }

  bool get _fefo => _llena == null || equivaleAFefo(_llena!, _lotes ?? const <LoteAlmacenEntity>[]);

  bool get _valido => _botella != null && _llena != null && (_fefo || _motivo.text.trim().isNotEmpty);

  Future<void> _confirmar() async {
    final NavigatorState navigator = Navigator.of(context);
    final BotellaOxigenoEntity b = _botella!;
    final String vehiculo = context.read<RfVehiculoCubit>().state.vehiculo?.matricula.toUpperCase() ?? 'el vehículo';
    final String? error = await context.read<RfVehiculoCubit>().cambiarBotella(
      b,
      _llena!,
      motivoNoFefo: _fefo ? null : _motivo.text.trim(),
    );
    if (!mounted) {
      return;
    }
    if (error == null) {
      navigator.pop();
    }
    await showProfessionalResultDialog(
      navigator.context,
      title: error == null ? 'Botella sustituida' : 'No se ha podido cambiar',
      message: error ??
          'La ${rfNombreBotella(b).toLowerCase()} de $vehiculo ha quedado al 100 % y la vacía pasa a recarga.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final RfVehiculoState state = context.watch<RfVehiculoCubit>().state;
    final List<LoteAlmacenEntity>? lotes = _lotes;
    return RfHojaStitch(
      titulo: 'Cambiar botella O₂',
      ocupado: state.procesando,
      children: <Widget>[
        if (state.botellas.length > 1)
          RfCampoEtiquetado(
            etiqueta: 'Botella a sustituir',
            child: DropdownButtonFormField<String>(
              initialValue: _botella?.clave,
              isExpanded: true,
              decoration: rfDecoracionCampo(),
              items: <DropdownMenuItem<String>>[
                for (final BotellaOxigenoEntity b in state.botellas)
                  DropdownMenuItem<String>(
                    value: b.clave,
                    child: Text('${rfNombreBotella(b, conPosicion: true)} · ${rfNivelBotella(b)}'),
                  ),
              ],
              onChanged: (String? clave) {
                _botella = state.botellas.firstWhere((BotellaOxigenoEntity b) => b.clave == clave);
                _cargarLotes();
              },
            ),
          ),
        RfCampoEtiquetado(
          etiqueta: 'Nueva botella llena (almacén)',
          child: switch (lotes) {
            null => const LinearProgressIndicator(color: AppColors.primary),
            <LoteAlmacenEntity>[] => Text(
              'No hay botellas llenas de este tipo en el almacén. Registra una entrada antes de hacer el cambio.',
              style: JefaturaTexto.labelMd.copyWith(color: AppColors.emergency),
            ),
            _ => DropdownButtonFormField<String>(
              key: ValueKey<String?>(_botella?.clave),
              initialValue: _llena?.stockId,
              isExpanded: true,
              decoration: rfDecoracionCampo(),
              items: <DropdownMenuItem<String>>[
                for (final LoteAlmacenEntity l in lotes)
                  DropdownMenuItem<String>(
                    value: l.stockId,
                    child: Text(rfTextoLote(l), overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (String? id) =>
                  setState(() => _llena = lotes.firstWhere((LoteAlmacenEntity l) => l.stockId == id)),
            ),
          },
        ),
        if (!_fefo)
          RfCampoEtiquetado(
            etiqueta: 'Motivo (no es la que antes caduca)',
            child: TextField(
              controller: _motivo,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              decoration: rfDecoracionCampo(hint: 'Ej. la otra está en la base sur'),
            ),
          ),
        const SizedBox(height: 4),
        RfBotonPrincipal(
          texto: 'Confirmar cambio',
          icono: Icons.swap_horiz_rounded,
          ocupado: state.procesando,
          onPressed: _valido ? _confirmar : null,
        ),
      ],
    );
  }
}
