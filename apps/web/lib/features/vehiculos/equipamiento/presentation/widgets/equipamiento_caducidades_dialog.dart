import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/handlers/crud_operation_handler.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/vehiculos/equipamiento/presentation/bloc/equipamiento_vehiculo_bloc.dart';
import 'package:ambutrack_web/features/vehiculos/equipamiento/presentation/bloc/equipamiento_vehiculo_event.dart';
import 'package:ambutrack_web/features/vehiculos/equipamiento/presentation/bloc/equipamiento_vehiculo_state.dart';
import 'package:ambutrack_web/features/vehiculos/equipamiento/presentation/widgets/equipamiento_columns.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Líneas de material que piden caducidad y aún no la tienen
List<StockVehiculoEntity> caducidadesPendientes(List<StockVehiculoEntity> lineas) => lineas
    .where((StockVehiculoEntity l) => !l.excluido && !l.esDocumento && l.requiereCaducidad && l.fechaCaducidad == null)
    .toList();

/// Carga en bloque de las caducidades pendientes de un vehículo: solo se guardan las filas con fecha
class EquipamientoCaducidadesDialog extends StatefulWidget {
  const EquipamientoCaducidadesDialog({required this.lineas, super.key});

  /// Líneas pendientes (ver [caducidadesPendientes])
  final List<StockVehiculoEntity> lineas;

  @override
  State<EquipamientoCaducidadesDialog> createState() => _EquipamientoCaducidadesDialogState();
}

class _EquipamientoCaducidadesDialogState extends State<EquipamientoCaducidadesDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final Map<String, _FilaDatos> _datos = <String, _FilaDatos>{
    for (final StockVehiculoEntity l in widget.lineas) l.id: _FilaDatos(l),
  };
  bool _isSaving = false;

  int get _completas => _datos.values.where((_FilaDatos d) => d.fecha != null).length;

  @override
  void dispose() {
    for (final _FilaDatos d in _datos.values) {
      d.dispose();
    }
    super.dispose();
  }

  void _onBlocState(BuildContext context, EquipamientoVehiculoState state) {
    if (!_isSaving) {
      return;
    }
    if (state.resultado == EquipamientoResultado.exito) {
      unawaited(CrudOperationHandler.handleSuccess(
        context: context,
        isSaving: _isSaving,
        isEditing: true,
        entityName: 'Caducidades',
        onClose: _reset,
      ));
    } else if (state.resultado == EquipamientoResultado.error) {
      unawaited(CrudOperationHandler.handleError(
        context: context,
        isSaving: _isSaving,
        isEditing: true,
        entityName: 'Caducidades',
        errorMessage: state.error ?? 'Error desconocido',
        onClose: _reset,
      ));
    }
  }

  void _reset() {
    if (mounted) {
      setState(() => _isSaving = false);
    }
  }

  void _onSave() {
    if (_completas == 0 || !_formKey.currentState!.validate()) {
      return;
    }
    final List<CaducidadRegistro> registros = <CaducidadRegistro>[
      for (final _FilaDatos d in _datos.values)
        if (d.fecha != null)
          CaducidadRegistro(
            id: d.linea.id,
            cantidad: int.tryParse(d.cantidad.text) ?? d.linea.cantidadActual,
            fechaCaducidad: d.fecha!,
            lote: d.lote.text.trim(),
          ),
    ];
    setState(() => _isSaving = true);
    unawaited(showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => AppLoadingOverlay(
        message: 'Registrando ${registros.length} caducidades...',
        color: AppColors.secondary,
        icon: Icons.event_available,
      ),
    ));
    context.read<EquipamientoVehiculoBloc>().add(EquipamientoCaducidadesRequested(registros));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EquipamientoVehiculoBloc, EquipamientoVehiculoState>(
      listenWhen: (EquipamientoVehiculoState a, EquipamientoVehiculoState b) => a.operacion != b.operacion,
      listener: _onBlocState,
      child: GestionFormDialog(
        title: 'Caducidades pendientes',
        subtitle: '${widget.lineas.length} items sin fecha · $_completas para guardar',
        icon: Icons.event_available,
        size: GestionFormSize.large,
        formKey: _formKey,
        isEditing: true,
        isSaving: _isSaving,
        saveLabel: _completas == 0 ? 'Guardar' : 'Guardar $_completas',
        onSave: _onSave,
        children: <Widget>[
          const _Ayuda(),
          const _Cabecera(),
          for (final StockVehiculoEntity l in widget.lineas)
            _FilaCaducidad(datos: _datos[l.id]!, onFecha: () => setState(() {})),
        ],
      ),
    );
  }
}

/// Controladores de una fila
class _FilaDatos {
  _FilaDatos(this.linea)
      : cantidad = TextEditingController(text: '${linea.cantidadActual}'),
        lote = TextEditingController(text: linea.lote ?? '');

  final StockVehiculoEntity linea;
  final TextEditingController cantidad;
  final TextEditingController lote;
  DateTime? fecha;

  void dispose() {
    cantidad.dispose();
    lote.dispose();
  }
}

class _Ayuda extends StatelessWidget {
  const _Ayuda();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
      ),
      child: const Row(
        children: <Widget>[
          Icon(Icons.info_outline, size: 18, color: AppColors.info),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Revisa el material del vehículo y anota la caducidad más próxima de cada item. '
              'Las filas sin fecha se quedan pendientes; puedes completarlas en otro momento.',
              style: TextStyle(fontSize: 12.5, color: AppColors.gray700, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  static const TextStyle _s = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.gray500);

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Expanded(child: Text('ITEM', style: _s)),
          SizedBox(width: 90, child: Text('CANTIDAD', style: _s)),
          SizedBox(width: 12),
          SizedBox(width: 170, child: Text('Nº DE LOTE', style: _s)),
          SizedBox(width: 12),
          SizedBox(width: 190, child: Text('CADUCIDAD', style: _s)),
        ],
      ),
    );
  }
}

class _FilaCaducidad extends StatelessWidget {
  const _FilaCaducidad({required this.datos, required this.onFecha});

  final _FilaDatos datos;
  final VoidCallback onFecha;

  @override
  Widget build(BuildContext context) {
    final StockVehiculoEntity l = datos.linea;
    final DateTime hoy = DateTime.now();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.gray200))),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.productoNombre ?? 'Producto',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray900),
                ),
                Text(
                  '${equipamientoSeccion(l)} · requeridas ${l.cantidadMinima ?? '-'}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.gray500),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 90,
            child: GestionTextField(
              controller: datos.cantidad,
              textAlign: TextAlign.end,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 170, child: GestionTextField(controller: datos.lote, hint: 'Opcional')),
          const SizedBox(width: 12),
          SizedBox(
            width: 190,
            child: GestionDateField(
              value: datos.fecha,
              firstDate: DateTime(hoy.year - 5),
              lastDate: DateTime(hoy.year + 15),
              onChanged: (DateTime? v) {
                datos.fecha = v;
                onFecha();
              },
            ),
          ),
        ],
      ),
    );
  }
}
