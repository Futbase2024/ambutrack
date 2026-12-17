import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/almacen/presentation/bloc/producto/producto_bloc.dart';
import 'package:ambutrack_web/features/almacen/presentation/bloc/producto/producto_state.dart';
import 'package:ambutrack_web/features/almacen/presentation/bloc/stock/stock_bloc.dart';
import 'package:ambutrack_web/features/almacen/presentation/bloc/stock/stock_event.dart';
import 'package:ambutrack_web/features/almacen/presentation/bloc/stock/stock_state.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_planificador.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_vehiculo_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_vehiculo_state.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/albaran_transferencia_pdf.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_confirmar.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_destino.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_lote.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_estado_view.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_responsable.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_resultado_view.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_wizard_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Asistente para transferir un lote del almacén a un vehículo: lote → destino → confirmar
class TransferirLoteDialog extends StatelessWidget {
  const TransferirLoteDialog({required this.stock, super.key});

  final StockEntity stock;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransferenciaVehiculoCubit>(
      create: (BuildContext _) => getIt<TransferenciaVehiculoCubit>()..cargarDestinos(stock.idProducto),
      child: _TransferirLoteWizard(stock: stock),
    );
  }
}

class _TransferirLoteWizard extends StatefulWidget {
  const _TransferirLoteWizard({required this.stock});

  final StockEntity stock;

  @override
  State<_TransferirLoteWizard> createState() => _TransferirLoteWizardState();
}

class _TransferirLoteWizardState extends State<_TransferirLoteWizard> {
  static const List<String> _pasos = <String>['Material', 'Destino', 'Confirmar'];

  final ConfirmacionControllers _ctrl = ConfirmacionControllers();
  late final List<StockEntity> _lotes;
  ProductoEntity? _producto;
  int _paso = 0;
  StockEntity? _lote;
  int _cantidad = 1;
  DestinoVehiculo? _destino;
  MotivoTransferencia _motivo = MotivoTransferencia.reposicionDotacion;
  bool _imprimir = true;

  @override
  void initState() {
    super.initState();
    final StockState s = context.read<StockBloc>().state;
    final List<StockEntity> stocks = s is StockLoaded ? s.stocks : <StockEntity>[widget.stock];
    _lotes = TransferenciaPlanificador.lotesFefo(stocks, widget.stock.idProducto, almacenId: widget.stock.idAlmacen);
    _lote = _lotes.where((StockEntity l) => l.id == widget.stock.id).firstOrNull ?? _lotes.firstOrNull;
    final ProductoState p = context.read<ProductoBloc>().state;
    if (p is ProductoLoaded) {
      _producto = p.productos.where((ProductoEntity e) => e.id == widget.stock.idProducto).firstOrNull;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String get _nombre => _producto?.nombre ?? 'Producto';
  int get _maxLote => _lote?.cantidadDisponible.floor() ?? 0;
  bool get _fueraFefo => _lote != null && !TransferenciaPlanificador.esFefo(_lote!, _lotes);

  String get _motivoTexto =>
      _motivo == MotivoTransferencia.otro ? _ctrl.otroMotivo.text.trim() : _motivo.label;

  List<TransferenciaItem> get _items => _lote == null
      ? <TransferenciaItem>[]
      : <TransferenciaItem>[
          TransferenciaItem(lote: _lote!, cantidad: _cantidad, productoNombre: _nombre, unidad: _producto?.unidadMedida),
        ];

  bool get _puedeSeguir {
    switch (_paso) {
      case 0:
        return _lote != null && _cantidad >= 1 && _cantidad <= _maxLote;
      case 1:
        return _destino != null;
      default:
        return _motivoTexto.isNotEmpty && (!_fueraFefo || _ctrl.motivoNoFefo.text.trim().isNotEmpty);
    }
  }

  void _elegirDestino(DestinoVehiculo d) => setState(() {
        _destino = d;
        if (d.faltan > 0) {
          _cantidad = d.faltan.clamp(1, _maxLote);
        }
      });

  void _siguiente() {
    if (_paso < 2) {
      setState(() => _paso++);
      return;
    }
    unawaited(
      context.read<TransferenciaVehiculoCubit>().ejecutar(
            items: _items,
            vehiculoId: _destino!.vehiculo.id,
            motivo: _motivoTexto,
            motivoNoFefo: _fueraFefo ? _ctrl.motivoNoFefo.text.trim() : null,
          ),
    );
  }

  Future<void> _alTerminar(BuildContext context, TransferenciaVehiculoState s) async {
    final List<TransferenciaResultado> r = s.resultados!;
    if (r.any((TransferenciaResultado e) => e.ok)) {
      context.read<StockBloc>().add(const StockLoadAllRequested());
      if (_imprimir) {
        await AlbaranTransferenciaPdf.imprimir(
          vehiculo: _destino!.vehiculo,
          resultados: r,
          motivo: _motivoTexto,
          responsable: transferenciaResponsable(context),
          cnPorProducto: transferenciaCnPorProducto(context),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TransferenciaVehiculoCubit, TransferenciaVehiculoState>(
      listenWhen: (TransferenciaVehiculoState a, TransferenciaVehiculoState b) => !a.terminado && b.terminado,
      listener: _alTerminar,
      builder: (BuildContext context, TransferenciaVehiculoState s) {
        if (s.terminado) {
          return TransferenciaWizardFrame(
            titulo: 'Transferencia completada',
            icono: Icons.local_shipping_outlined,
            pasos: _pasos,
            pasoActual: _pasos.length,
            onCerrar: () => Navigator.of(context).pop(),
            onSiguiente: () => Navigator.of(context).pop(),
            siguienteLabel: 'Cerrar',
            siguienteIcono: Icons.check,
            cerrarLabel: 'Cerrar',
            child: TransferenciaResultadoView(resultados: s.resultados!, matricula: _destino!.vehiculo.matricula),
          );
        }
        return TransferenciaWizardFrame(
          titulo: 'Transferir a vehículo',
          subtitulo: _nombre,
          icono: Icons.local_shipping_outlined,
          pasos: _pasos,
          pasoActual: _paso,
          ocupado: s.ejecutando,
          onCerrar: () => Navigator.of(context).pop(),
          onAtras: _paso == 0 ? null : () => setState(() => _paso--),
          onSiguiente: _puedeSeguir ? _siguiente : null,
          siguienteLabel: _paso < 2 ? 'Siguiente' : 'Transferir',
          siguienteIcono: _paso < 2 ? Icons.arrow_forward : Icons.local_shipping_outlined,
          child: _cuerpo(s),
        );
      },
    );
  }

  Widget _cuerpo(TransferenciaVehiculoState s) {
    switch (_paso) {
      case 0:
        return PasoLote(
          producto: _producto,
          lotes: _lotes,
          seleccionado: _lote,
          onLote: (StockEntity l) => setState(() {
            _lote = l;
            _cantidad = _cantidad.clamp(1, l.cantidadDisponible.floor());
          }),
          cantidad: _cantidad,
          onCantidad: (int v) => setState(() => _cantidad = v),
        );
      case 1:
        return TransferenciaEstadoView(
          cargando: s.cargando,
          error: s.error,
          onReintentar: () => context.read<TransferenciaVehiculoCubit>().cargarDestinos(widget.stock.idProducto),
          child: PasoDestino(destinos: s.destinos, seleccionado: _destino?.vehiculo.id, onDestino: _elegirDestino),
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (_destino != null && _destino!.faltan > 0 && _cantidad < _destino!.faltan)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TransferenciaAviso(
                  texto: 'Con ${_destino!.vehiculo.matricula} seguirán faltando ${_destino!.faltan - _cantidad} '
                      'unidades para completar su dotación.',
                ),
              ),
            PasoConfirmar(
              vehiculo: _destino!.vehiculo,
              items: _items,
              motivo: _motivo,
              onMotivo: (MotivoTransferencia m) => setState(() => _motivo = m),
              controllers: _ctrl,
              pedirMotivoNoFefo: _fueraFefo,
              imprimir: _imprimir,
              onImprimir: (bool v) => setState(() => _imprimir = v),
              onTextoCambiado: () => setState(() {}),
            ),
          ],
        );
    }
  }
}
