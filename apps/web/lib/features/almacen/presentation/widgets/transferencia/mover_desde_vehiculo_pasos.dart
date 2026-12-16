import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_state.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_confirmar_movimiento.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_destino_movimiento.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_elegir_vehiculo.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/paso_lotes_vehiculo.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_estado_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Contenido del paso actual del asistente "Mover desde vehículo"
class MoverDesdeVehiculoPasos extends StatelessWidget {
  const MoverDesdeVehiculoPasos({
    required this.paso,
    required this.estado,
    required this.origen,
    required this.onOrigen,
    required this.destino,
    required this.onDestino,
    required this.vehiculoDestino,
    required this.onVehiculoDestino,
    required this.almacen,
    required this.onAlmacen,
    required this.motivo,
    required this.onMotivo,
    required this.otroMotivo,
    required this.imprimir,
    required this.onImprimir,
    required this.onTextoCambiado,
    super.key,
  });

  final int paso;
  final MoverVehiculoState estado;
  final VehiculoEntity? origen;
  final ValueChanged<VehiculoEntity> onOrigen;
  final DestinoMovimiento destino;
  final ValueChanged<DestinoMovimiento> onDestino;
  final VehiculoEntity? vehiculoDestino;
  final ValueChanged<VehiculoEntity> onVehiculoDestino;
  final AlmacenEntity? almacen;
  final ValueChanged<AlmacenEntity> onAlmacen;
  final MotivoMovimiento motivo;
  final ValueChanged<MotivoMovimiento> onMotivo;
  final TextEditingController otroMotivo;
  final bool imprimir;
  final ValueChanged<bool> onImprimir;
  final VoidCallback onTextoCambiado;

  @override
  Widget build(BuildContext context) {
    final MoverVehiculoCubit cubit = context.read<MoverVehiculoCubit>();
    switch (paso) {
      case 0:
        return TransferenciaEstadoView(
          cargando: estado.cargando,
          error: estado.error,
          onReintentar: cubit.cargarInicial,
          child: PasoElegirVehiculo(
            vehiculos: estado.vehiculos,
            seleccionado: origen?.id,
            onVehiculo: onOrigen,
            aviso: 'Elige el vehículo del que sale el material. En el siguiente paso verás sus lotes '
                'y podrás elegir qué y cuánto mover.',
          ),
        );
      case 1:
        return TransferenciaEstadoView(
          cargando: estado.cargando,
          error: estado.error,
          mensajeCarga: 'Cargando el material del vehículo...',
          onReintentar: () => cubit.cargarLotes(origen!.id),
          child: PasoLotesVehiculo(
            vehiculo: origen!,
            lotes: estado.lotes,
            onCantidad: cubit.editarCantidad,
            onAlternar: cubit.alternar,
            onTodos: cubit.marcarTodos,
          ),
        );
      case 2:
        return PasoDestinoMovimiento(
          destino: destino,
          onDestino: onDestino,
          vehiculos: estado.vehiculos.where((VehiculoEntity v) => v.id != origen?.id).toList(),
          vehiculoDestino: vehiculoDestino,
          onVehiculo: onVehiculoDestino,
          almacenes: estado.almacenes,
          almacenDestino: almacen,
          onAlmacen: onAlmacen,
        );
      default:
        final bool aAlmacen = destino == DestinoMovimiento.almacen;
        return PasoConfirmarMovimiento(
          origen: origen!.matricula,
          destino: aAlmacen ? (almacen?.nombre ?? '') : (vehiculoDestino?.matricula ?? ''),
          destinoEsAlmacen: aAlmacen,
          items: estado.seleccionados,
          motivo: motivo,
          onMotivo: onMotivo,
          otroMotivo: otroMotivo,
          imprimir: imprimir,
          onImprimir: onImprimir,
          onTextoCambiado: onTextoCambiado,
        );
    }
  }
}
