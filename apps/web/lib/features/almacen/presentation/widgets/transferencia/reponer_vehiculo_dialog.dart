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
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_elegir_vehiculo.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_lineas_reposicion.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_estado_view.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_responsable.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_resultado_view.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_wizard_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Asistente para completar de una vez la dotación de un vehículo desde el almacén (FEFO automático)
class ReponerVehiculoDialog extends StatelessWidget {
  const ReponerVehiculoDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransferenciaVehiculoCubit>(
      create: (BuildContext _) => getIt<TransferenciaVehiculoCubit>()..cargarVehiculos(),
      child: const _ReponerWizard(),
    );
  }
}

class _ReponerWizard extends StatefulWidget {
  const _ReponerWizard();

  @override
  State<_ReponerWizard> createState() => _ReponerWizardState();
}

class _ReponerWizardState extends State<_ReponerWizard> {
  static const List<String> _pasos = <String>['Vehículo', 'Material', 'Confirmar'];

  final ConfirmacionControllers _ctrl = ConfirmacionControllers();
  int _paso = 0;
  VehiculoEntity? _vehiculo;
  MotivoTransferencia _motivo = MotivoTransferencia.reposicionDotacion;
  bool _imprimir = true;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  TransferenciaVehiculoCubit get _cubit => context.read<TransferenciaVehiculoCubit>();

  List<StockEntity> get _stocks {
    final StockState s = context.read<StockBloc>().state;
    return s is StockLoaded ? s.stocks : <StockEntity>[];
  }

  String? _unidad(String productoId) {
    final ProductoState p = context.read<ProductoBloc>().state;
    if (p is! ProductoLoaded) {
      return null;
    }
    return p.productos.where((ProductoEntity e) => e.id == productoId).firstOrNull?.unidadMedida;
  }

  String get _motivoTexto =>
      _motivo == MotivoTransferencia.otro ? _ctrl.otroMotivo.text.trim() : _motivo.label;

  List<TransferenciaItem> _items(List<LineaReposicion> lineas) {
    return <TransferenciaItem>[
      for (final LineaReposicion l in lineas.where((LineaReposicion e) => e.incluida && e.cantidad > 0))
        ...TransferenciaPlanificador.repartirFefo(
          cantidad: l.cantidad,
          lotes: l.lotesFefo,
          productoNombre: l.linea.productoNombre ?? l.linea.nombreComercial ?? 'Producto',
          unidad: _unidad(l.linea.productoId),
        ),
    ];
  }

  bool _puedeSeguir(TransferenciaVehiculoState s) {
    switch (_paso) {
      case 0:
        return _vehiculo != null;
      case 1:
        return !s.cargando && _items(s.lineas).isNotEmpty;
      default:
        return _motivoTexto.isNotEmpty;
    }
  }

  void _siguiente(TransferenciaVehiculoState s) {
    if (_paso == 0) {
      unawaited(_cubit.cargarReposicion(_vehiculo!.id, _stocks));
    }
    if (_paso < 2) {
      setState(() => _paso++);
      return;
    }
    unawaited(_cubit.ejecutar(items: _items(s.lineas), vehiculoId: _vehiculo!.id, motivo: _motivoTexto));
  }

  Future<void> _alTerminar(BuildContext context, TransferenciaVehiculoState s) async {
    final List<TransferenciaResultado> r = s.resultados!;
    if (!r.any((TransferenciaResultado e) => e.ok)) {
      return;
    }
    context.read<StockBloc>().add(const StockLoadAllRequested());
    if (_imprimir) {
      await AlbaranTransferenciaPdf.imprimir(
        vehiculo: _vehiculo!,
        resultados: r,
        motivo: _motivoTexto,
        responsable: transferenciaResponsable(context),
        cnPorProducto: transferenciaCnPorProducto(context),
      );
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
            titulo: 'Reposición completada',
            icono: Icons.inventory_outlined,
            pasos: _pasos,
            pasoActual: _pasos.length,
            onCerrar: () => Navigator.of(context).pop(),
            onSiguiente: () => Navigator.of(context).pop(),
            siguienteLabel: 'Cerrar',
            siguienteIcono: Icons.check,
            cerrarLabel: 'Cerrar',
            child: TransferenciaResultadoView(resultados: s.resultados!, matricula: _vehiculo!.matricula),
          );
        }
        final int total = _items(s.lineas).length;
        return TransferenciaWizardFrame(
          titulo: 'Reponer vehículo',
          subtitulo: _vehiculo == null
              ? 'Completa la dotación sanitaria de un vehículo desde el almacén'
              : '${_vehiculo!.matricula} · ${_vehiculo!.marca} ${_vehiculo!.modelo}',
          icono: Icons.inventory_outlined,
          pasos: _pasos,
          pasoActual: _paso,
          ocupado: s.ejecutando,
          onCerrar: () => Navigator.of(context).pop(),
          onAtras: _paso == 0 ? null : () => setState(() => _paso--),
          onSiguiente: _puedeSeguir(s) ? () => _siguiente(s) : null,
          siguienteLabel: _paso < 2
              ? 'Siguiente'
              : (s.ejecutando ? 'Transfiriendo ${s.progreso}/$total...' : 'Reponer'),
          siguienteIcono: _paso < 2 ? Icons.arrow_forward : Icons.local_shipping_outlined,
          child: _PasoActual(
            paso: _paso,
            estado: s,
            vehiculo: _vehiculo,
            onVehiculo: (VehiculoEntity v) => setState(() => _vehiculo = v),
            onReintentarVehiculos: _cubit.cargarVehiculos,
            onReintentarLineas: () => _cubit.cargarReposicion(_vehiculo!.id, _stocks),
            confirmar: _paso == 2
                ? PasoConfirmar(
                    vehiculo: _vehiculo!,
                    items: _items(s.lineas),
                    motivo: _motivo,
                    onMotivo: (MotivoTransferencia m) => setState(() => _motivo = m),
                    controllers: _ctrl,
                    pedirMotivoNoFefo: false,
                    imprimir: _imprimir,
                    onImprimir: (bool v) => setState(() => _imprimir = v),
                    onTextoCambiado: () => setState(() {}),
                  )
                : null,
          ),
        );
      },
    );
  }
}

/// Contenido del paso actual de la reposición
class _PasoActual extends StatelessWidget {
  const _PasoActual({
    required this.paso,
    required this.estado,
    required this.vehiculo,
    required this.onVehiculo,
    required this.onReintentarVehiculos,
    required this.onReintentarLineas,
    required this.confirmar,
  });

  final int paso;
  final TransferenciaVehiculoState estado;
  final VehiculoEntity? vehiculo;
  final ValueChanged<VehiculoEntity> onVehiculo;
  final VoidCallback onReintentarVehiculos;
  final VoidCallback onReintentarLineas;
  final Widget? confirmar;

  @override
  Widget build(BuildContext context) {
    final TransferenciaVehiculoCubit cubit = context.read<TransferenciaVehiculoCubit>();
    if (paso == 0) {
      return TransferenciaEstadoView(
        cargando: estado.cargando,
        error: estado.error,
        onReintentar: onReintentarVehiculos,
        child: PasoElegirVehiculo(vehiculos: estado.vehiculos, seleccionado: vehiculo?.id, onVehiculo: onVehiculo),
      );
    }
    if (paso == 1) {
      return TransferenciaEstadoView(
        cargando: estado.cargando,
        error: estado.error,
        mensajeCarga: 'Revisando la dotación...',
        onReintentar: onReintentarLineas,
        child: PasoLineasReposicion(
          vehiculo: vehiculo!,
          lineas: estado.lineas,
          onCantidad: (int i, int v) => cubit.editarLinea(i, cantidad: v),
          onAlternar: cubit.alternarLinea,
          onTodas: cubit.marcarTodas,
        ),
      );
    }
    return confirmar!;
  }
}
