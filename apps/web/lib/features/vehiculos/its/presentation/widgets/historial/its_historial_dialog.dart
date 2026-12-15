import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_historial_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_historial_state.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/utils/its_certificado.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/historial/its_historial_cabecera.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/historial/its_historial_lista.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_acciones.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_presentacion.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Historial de ITS de un vehículo: ver certificado, registrar, editar y eliminar (admin).
///
/// Requiere un [ItsHistorialCubit] en el contexto. Se cierra con `true` si hubo cambios.
class ItsHistorialDialog extends StatefulWidget {
  const ItsHistorialDialog({required this.vehiculo, super.key});

  final ItsVehiculoRef vehiculo;

  @override
  State<ItsHistorialDialog> createState() => _ItsHistorialDialogState();
}

class _ItsHistorialDialogState extends State<ItsHistorialDialog> {
  final bool _puedeEscribir = ItsPresentacion.puedeEscribir();
  final bool _esAdmin = ItsPresentacion.esAdmin();
  bool _cambios = false;
  bool _eliminando = false;

  ItsHistorialCubit get _cubit => context.read<ItsHistorialCubit>();

  /// Intervalo actual del vehículo (el estado recargado manda sobre el inicial)
  ItsVehiculoRef get _vehiculo {
    final ItsEstadoVehiculoEntity? e = _cubit.state.estado;
    return e == null ? widget.vehiculo : ItsVehiculoRef.desde(e);
  }

  Future<void> _abrirFormulario({VehiculoItsEntity? its}) async {
    final bool ok = await ItsAcciones.formulario(context, _vehiculo, its: its);
    if (ok && mounted) {
      _cambios = true;
      unawaited(_cubit.cargar());
    }
  }

  Future<void> _verCertificado(VehiculoItsEntity its) async {
    final String? path = its.documentoPath;
    if (path == null) {
      return;
    }
    final bool ok = await ItsCertificado.abrir(() => _cubit.urlCertificado(path));
    if (!ok && mounted) {
      await showResultDialog(
        context: context,
        title: 'No se pudo abrir el certificado',
        message: 'Inténtalo de nuevo en unos segundos.',
        type: ResultType.error,
      );
    }
  }

  Future<void> _eliminar(VehiculoItsEntity its) async {
    final bool? confirmado = await showConfirmationDialog(
      context: context,
      title: 'Eliminar ITS',
      message: 'Esta acción es permanente y no se puede deshacer.',
      itemDetails: <String, String>{
        'Vehículo': widget.vehiculo.matricula,
        'Fecha': GestionFormatters.fecha(its.fechaInspeccion),
        'Resultado': its.resultado.etiqueta,
        'Entidad': its.entidadCertificadora,
      },
    );
    if (confirmado != true || !mounted) {
      return;
    }
    setState(() => _eliminando = true);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext _) => const AppLoadingOverlay(
          message: 'Eliminando ITS...',
          color: AppColors.emergency,
          icon: Icons.delete_forever,
        ),
      ),
    );
    unawaited(_cubit.eliminar(its.id));
  }

  Future<void> _onState(BuildContext context, ItsHistorialState state) async {
    if (!_eliminando || state.operacion == ItsHistorialOperacion.eliminando) {
      return;
    }
    if (state.operacion != ItsHistorialOperacion.eliminada && state.operacion != ItsHistorialOperacion.error) {
      return;
    }
    setState(() => _eliminando = false);
    Navigator.of(context).pop(); // cierra el overlay
    if (state.operacion == ItsHistorialOperacion.eliminada) {
      _cambios = true;
      await GestionFeedback.eliminado(context, entidad: 'ITS', nombre: widget.vehiculo.matricula);
      return;
    }
    await showResultDialog(
      context: context,
      title: 'No se pudo eliminar la ITS',
      message: 'La inspección no se ha eliminado.',
      details: state.errorOperacion,
      type: ResultType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 640),
          child: BlocConsumer<ItsHistorialCubit, ItsHistorialState>(
            listener: _onState,
            builder: (BuildContext context, ItsHistorialState state) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ItsHistorialCabecera(
                  matricula: widget.vehiculo.matricula,
                  estado: state.estado,
                  onRegistrar: _puedeEscribir ? _abrirFormulario : null,
                  onCerrar: () => Navigator.of(context).pop(_cambios),
                ),
                Flexible(child: _ItsHistorialCuerpo(state: state, acciones: _acciones)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ItsHistorialAcciones get _acciones => ItsHistorialAcciones(
        onVerCertificado: _verCertificado,
        onEditar: _puedeEscribir ? (VehiculoItsEntity its) => _abrirFormulario(its: its) : null,
        onEliminar: _esAdmin ? _eliminar : null,
      );
}

class _ItsHistorialCuerpo extends StatelessWidget {
  const _ItsHistorialCuerpo({required this.state, required this.acciones});

  final ItsHistorialState state;
  final ItsHistorialAcciones acciones;

  @override
  Widget build(BuildContext context) {
    if (state.cargando && state.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final String? error = state.error;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(error, style: const TextStyle(fontSize: 13, color: AppColors.error)),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 12, 12),
      child: ItsHistorialLista(items: state.items, acciones: acciones),
    );
  }
}
