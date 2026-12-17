import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/almacen/presentation/bloc/stock/stock_bloc.dart';
import 'package:ambutrack_web/features/almacen/presentation/bloc/stock/stock_event.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_state.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/albaran_transferencia_pdf.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/mover_desde_vehiculo_pasos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/movimiento_resultado_view.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_responsable.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_wizard_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Asistente para sacar material sanitario de un vehículo: a otro vehículo o de vuelta al almacén
class MoverDesdeVehiculoDialog extends StatelessWidget {
  const MoverDesdeVehiculoDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MoverVehiculoCubit>(
      create: (BuildContext _) => getIt<MoverVehiculoCubit>()..cargarInicial(),
      child: const _MoverWizard(),
    );
  }
}

class _MoverWizard extends StatefulWidget {
  const _MoverWizard();

  @override
  State<_MoverWizard> createState() => _MoverWizardState();
}

class _MoverWizardState extends State<_MoverWizard> {
  static const List<String> _pasos = <String>['Origen', 'Material', 'Destino', 'Confirmar'];

  final TextEditingController _otroMotivo = TextEditingController();
  int _paso = 0;
  VehiculoEntity? _origen;
  DestinoMovimiento _destino = DestinoMovimiento.vehiculo;
  VehiculoEntity? _vehiculoDestino;
  AlmacenEntity? _almacen;
  MotivoMovimiento _motivo = MotivoMovimiento.redistribucion;
  bool _imprimir = true;

  @override
  void dispose() {
    _otroMotivo.dispose();
    super.dispose();
  }

  MoverVehiculoCubit get _cubit => context.read<MoverVehiculoCubit>();

  bool get _aAlmacen => _destino == DestinoMovimiento.almacen;

  String get _motivoTexto => _motivo == MotivoMovimiento.otro ? _otroMotivo.text.trim() : _motivo.label;

  String get _destinoTexto => _aAlmacen ? (_almacen?.nombre ?? '') : (_vehiculoDestino?.matricula ?? '');

  bool _puedeSeguir(MoverVehiculoState s) {
    return switch (_paso) {
      0 => _origen != null,
      1 => !s.cargando && s.seleccionados.isNotEmpty,
      2 => _aAlmacen ? _almacen != null : _vehiculoDestino != null,
      _ => _motivoTexto.isNotEmpty,
    };
  }

  void _siguiente() {
    if (_paso == 0) {
      unawaited(_cubit.cargarLotes(_origen!.id));
    }
    if (_paso < _pasos.length - 1) {
      setState(() => _paso++);
      return;
    }
    unawaited(_cubit.ejecutar(
      destino: _destino,
      motivo: _motivoTexto,
      vehiculoDestinoId: _vehiculoDestino?.id,
      almacenId: _almacen?.id,
    ));
  }

  void _elegirOrigen(VehiculoEntity v) {
    setState(() {
      _origen = v;
      if (_vehiculoDestino?.id == v.id) {
        _vehiculoDestino = null;
      }
    });
  }

  Future<void> _alTerminar(BuildContext context, MoverVehiculoState s) async {
    final List<MovimientoLoteResultado> ok = s.resultados!.where((MovimientoLoteResultado r) => r.ok).toList();
    if (ok.isEmpty) {
      return;
    }
    context.read<StockBloc>().add(const StockLoadAllRequested());
    if (!_imprimir) {
      return;
    }
    final Map<String, String> cn = transferenciaCnPorProducto(context);
    await AlbaranTransferenciaPdf.imprimirLineas(
      prefijo: _aAlmacen ? 'DV' : 'TV',
      referencia: _origen!.matricula,
      origen: '${_origen!.matricula}  ·  ${_origen!.marca} ${_origen!.modelo}',
      destino: _aAlmacen
          ? 'Almacén ${_almacen!.nombre}'
          : '${_vehiculoDestino!.matricula}  ·  ${_vehiculoDestino!.marca} ${_vehiculoDestino!.modelo}',
      lineas: <AlbaranLinea>[
        for (final MovimientoLoteResultado r in ok)
          AlbaranLinea(
            producto: r.item.productoNombre,
            lote: r.item.lote.lote,
            caducidad: r.item.lote.fechaCaducidad,
            cantidad: r.item.cantidad,
            codigoNacional: cn[r.item.linea.productoId],
          ),
      ],
      motivo: _motivoTexto,
      responsable: transferenciaResponsable(context),
      firmaEntrega: 'Entrega (vehículo ${_origen!.matricula})',
      firmaRecibe: _aAlmacen ? 'Recibe (almacén)' : 'Recibe (vehículo ${_vehiculoDestino!.matricula})',
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MoverVehiculoCubit, MoverVehiculoState>(
      listenWhen: (MoverVehiculoState a, MoverVehiculoState b) => !a.terminado && b.terminado,
      listener: _alTerminar,
      builder: (BuildContext context, MoverVehiculoState s) {
        if (s.terminado) {
          return TransferenciaWizardFrame(
            titulo: 'Movimiento completado',
            icono: Icons.swap_horiz,
            pasos: _pasos,
            pasoActual: _pasos.length,
            onCerrar: () => Navigator.of(context).pop(),
            onSiguiente: () => Navigator.of(context).pop(),
            siguienteLabel: 'Cerrar',
            siguienteIcono: Icons.check,
            cerrarLabel: 'Cerrar',
            child: MovimientoResultadoView(resultados: s.resultados!, destino: _destinoTexto),
          );
        }
        final bool ultimo = _paso == _pasos.length - 1;
        final int total = s.seleccionados.length;
        return TransferenciaWizardFrame(
          titulo: 'Mover desde vehículo',
          subtitulo: _origen == null
              ? 'Pasa material de un vehículo a otro o devuélvelo al almacén'
              : '${_origen!.matricula}${_destinoTexto.isEmpty ? '' : '  →  $_destinoTexto'}',
          icono: Icons.swap_horiz,
          pasos: _pasos,
          pasoActual: _paso,
          ocupado: s.ejecutando,
          onCerrar: () => Navigator.of(context).pop(),
          onAtras: _paso == 0 ? null : () => setState(() => _paso--),
          onSiguiente: _puedeSeguir(s) ? _siguiente : null,
          siguienteLabel: !ultimo ? 'Siguiente' : (s.ejecutando ? 'Moviendo ${s.progreso}/$total...' : 'Mover'),
          siguienteIcono: !ultimo ? Icons.arrow_forward : Icons.swap_horiz,
          child: MoverDesdeVehiculoPasos(
            paso: _paso,
            estado: s,
            origen: _origen,
            onOrigen: _elegirOrigen,
            destino: _destino,
            onDestino: (DestinoMovimiento d) => setState(() => _destino = d),
            vehiculoDestino: _vehiculoDestino,
            onVehiculoDestino: (VehiculoEntity v) => setState(() => _vehiculoDestino = v),
            almacen: _almacen,
            onAlmacen: (AlmacenEntity a) => setState(() => _almacen = a),
            motivo: _motivo,
            onMotivo: (MotivoMovimiento m) => setState(() => _motivo = m),
            otroMotivo: _otroMotivo,
            imprimir: _imprimir,
            onImprimir: (bool v) => setState(() => _imprimir = v),
            onTextoCambiado: () => setState(() {}),
          ),
        );
      },
    );
  }
}
