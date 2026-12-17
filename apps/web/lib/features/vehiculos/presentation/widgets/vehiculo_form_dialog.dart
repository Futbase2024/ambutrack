import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/utils/selector_archivo.dart';
import 'package:ambutrack_web/core/utils/storage_subida.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/handlers/crud_operation_handler.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/auth/data/mappers/user_mapper.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/bloc/vehiculos_bloc.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/bloc/vehiculos_event.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/bloc/vehiculos_state.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/widgets/form/vehiculo_form_body.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/widgets/form/vehiculo_form_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Diálogo para crear/editar vehículos
class VehiculoFormDialog extends StatefulWidget {
  const VehiculoFormDialog({super.key, this.vehiculo});

  final VehiculoEntity? vehiculo;

  @override
  State<VehiculoFormDialog> createState() => _VehiculoFormDialogState();
}

class _VehiculoFormDialogState extends State<VehiculoFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final VehiculoFormData _data = VehiculoFormData(original: widget.vehiculo);
  bool _isSaving = false;

  bool get _isEditing => widget.vehiculo != null;

  @override
  void dispose() {
    _data.dispose();
    super.dispose();
  }

  void _onBlocState(BuildContext context, VehiculosState state) {
    if (state is VehiculosLoaded) {
      CrudOperationHandler.handleSuccess(
        context: context,
        isSaving: _isSaving,
        isEditing: _isEditing,
        entityName: 'Vehículo',
        onClose: () => setState(() => _isSaving = false),
      );
    } else if (state is VehiculosError) {
      CrudOperationHandler.handleError(
        context: context,
        isSaving: _isSaving,
        isEditing: _isEditing,
        entityName: 'Vehículo',
        errorMessage: state.message,
        onClose: () => setState(() => _isSaving = false),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<VehiculosBloc, VehiculosState>(
      listener: _onBlocState,
      child: GestionFormDialog(
        title: _isEditing ? 'Editar vehículo' : 'Nuevo vehículo',
        subtitle: _isEditing ? widget.vehiculo!.matricula : null,
        icon: _isEditing ? Icons.edit_outlined : Icons.directions_car_outlined,
        size: GestionFormSize.large,
        formKey: _formKey,
        isEditing: _isEditing,
        isSaving: _isSaving,
        onSave: () => unawaited(_onSave()),
        children: <Widget>[
          VehiculoFormBody(data: _data, onChanged: () => setState(() {})),
        ],
      ),
    );
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) {
      debugPrint('❌ VehiculoFormDialog: Validación fallida');
      return;
    }
    final User? currentUser = Supabase.instance.client.auth.currentUser;
    final String empresaId = _empresaId(currentUser);

    setState(() => _isSaving = true);
    unawaited(showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AppLoadingOverlay(
          message: _isEditing ? 'Actualizando vehículo...' : 'Creando vehículo...',
          color: _isEditing ? AppColors.secondary : AppColors.primary,
          icon: _isEditing ? Icons.edit : Icons.directions_car,
        );
      },
    ));

    // La ficha técnica se sube antes: su URL va en el propio vehículo
    String? fichaUrl;
    final ArchivoElegido? fichaNueva = _data.ficha.archivoNuevo;
    if (fichaNueva != null) {
      try {
        fichaUrl = await StorageSubida.subir(carpeta: 'itv/$empresaId/fichas_tecnicas', archivo: fichaNueva);
      } on Exception catch (e) {
        debugPrint('❌ VehiculoFormDialog: error subiendo la ficha técnica: $e');
        if (!mounted) {
          return;
        }
        Navigator.of(context).pop();
        setState(() => _isSaving = false);
        await showResultDialog(
          context: context,
          title: 'No se pudo subir la ficha técnica',
          message: 'El vehículo no se ha guardado. Inténtalo de nuevo o quita el documento.',
          details: e.toString(),
          type: ResultType.error,
        );
        return;
      }
    }
    if (!mounted) {
      return;
    }

    final VehiculoEntity vehiculo = _construir(empresaId: empresaId, userId: currentUser?.id, fichaUrl: fichaUrl);
    debugPrint('🚗 VehiculoFormDialog: ${_isEditing ? "Actualizando" : "Creando"} ${vehiculo.matricula}');
    if (_isEditing) {
      context.read<VehiculosBloc>().add(VehiculoUpdateRequested(vehiculo: vehiculo));
    } else {
      context.read<VehiculosBloc>().add(VehiculoCreateRequested(vehiculo: vehiculo));
    }
  }

  /// Empresa del vehículo: la del original al editar, la del usuario al crear
  String _empresaId(User? currentUser) {
    if (_isEditing) {
      return widget.vehiculo!.empresaId;
    }
    final String? empresa = currentUser == null ? null : UserMapper.fromSupabaseUser(currentUser).empresaId;
    return empresa ?? '00000000-0000-0000-0000-000000000001';
  }

  VehiculoEntity _construir({required String empresaId, required String? userId, required String? fichaUrl}) {
    final VehiculoEntity? original = widget.vehiculo;
    final DateTime enUnAnio = DateTime.now().add(const Duration(days: 365));
    // Bastidor temporal si no se indica (solo al crear)
    final String bastidor = _data.numeroSerie.text.trim().isNotEmpty
        ? _data.numeroSerie.text.trim()
        : (original?.numeroBastidor ?? 'BASTIDOR-${DateTime.now().millisecondsSinceEpoch}');
    return VehiculoEntity(
      id: original?.id ?? '',
      matricula: _data.matricula.text.trim().toUpperCase(),
      tipoVehiculo: _data.tipo.text.trim(),
      categoria: original?.categoria ?? 'Ambulancia',
      marca: _data.marca.text.trim(),
      modelo: _data.modelo.text.trim(),
      anioFabricacion: int.parse(_data.anio.text.trim()),
      numeroBastidor: bastidor,
      estado: _data.estado,
      empresaId: empresaId,
      proximaItv: _data.fechaProximaItv ?? original?.proximaItv ?? enUnAnio,
      fechaVencimientoSeguro: _data.fechaVencimientoSeguro ?? original?.fechaVencimientoSeguro ?? enUnAnio,
      homologacionSanitaria: original?.homologacionSanitaria ?? 'PENDIENTE',
      fechaVencimientoHomologacion: original?.fechaVencimientoHomologacion ?? enUnAnio,
      createdAt: original?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
      // Campos que el formulario no edita: se conservan del original
      numeroInterno: original?.numeroInterno,
      alias: original?.alias,
      clasificacion: original?.clasificacion,
      equipamiento: original?.equipamiento,
      capacidadPasajeros: _data.sentadosValue,
      capacidadCamilla: _data.camillasValue,
      requiereCap: _data.requiereCap,
      numeroCarros: _data.numeroCarros,
      tieneSoporteSillaElectrica: _data.tieneSoporteSilla,
      kmActual: _data.kmActualValue,
      fechaAdquisicion: _data.fechaAdquisicion,
      fechaCaducidad: _data.fechaCaducidad,
      ubicacionActual: _data.ubicacionValue,
      observaciones: _data.observacionesValue,
      ultimoMantenimiento: _data.fechaUltimoMantenimiento,
      proximoMantenimiento: _data.proximoMantenimiento,
      kmProximoMantenimiento: _data.kmProxMantenimientoValue,
      fichaTecnica: _data.ficha.toEntity(url: fichaUrl),
      createdBy: original?.createdBy ?? userId,
      updatedBy: original == null ? null : userId,
    );
  }
}
