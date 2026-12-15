import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../bloc/registro_horario_bloc.dart';
import '../bloc/registro_horario_event.dart';
import 'cambiar_vehiculo/cambiar_vehiculo_widgets.dart';

/// Diálogo para cambiar de vehículo durante el turno
///
/// Muestra lista de vehículos disponibles y solicita ubicación GPS
/// antes de realizar el cambio.
class CambiarVehiculoDialog extends StatefulWidget {
  const CambiarVehiculoDialog({
    required this.vehiculoActual,
    super.key,
  });

  final VehiculoEntity vehiculoActual;

  @override
  State<CambiarVehiculoDialog> createState() => _CambiarVehiculoDialogState();
}

class _CambiarVehiculoDialogState extends State<CambiarVehiculoDialog> {
  bool _isLoading = true;
  bool _isChanging = false;
  List<VehiculoEntity> _vehiculos = <VehiculoEntity>[];
  VehiculoEntity? _vehiculoSeleccionado;
  Position? _posicion;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Cargar vehículos disponibles
      final vehiculoDs = VehiculoDataSourceFactory.createSupabase();
      final todosVehiculos = await vehiculoDs.getAll();

      // Filtrar vehículo actual
      _vehiculos = todosVehiculos.where((v) => v.id != widget.vehiculoActual.id).toList();

      // Obtener ubicación GPS
      _posicion = await _obtenerUbicacion();

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error al cargar vehículos: $e');
      if (!mounted) return;
      setState(() {
        _error = ErrorMapper.mensaje(e, accion: 'cargar los vehículos');
        _isLoading = false;
      });
    }
  }

  Future<Position?> _obtenerUbicacion() async {
    try {
      // Verificar permisos
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('Permisos de ubicación no otorgados');
      }

      // Obtener ubicación actual
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      debugPrint('❌ Error al obtener ubicación: $e');
      return null;
    }
  }

  Future<void> _confirmarCambio() async {
    if (_vehiculoSeleccionado == null) {
      await showProfessionalResultDialog(
        context,
        title: 'Selecciona un vehículo',
        message: 'Elige el vehículo al que quieres cambiar antes de continuar.',
        icon: Icons.warning_amber_rounded,
        iconColor: AppColors.warning,
      );
      return;
    }

    if (_posicion == null) {
      await showProfessionalResultDialog(
        context,
        title: 'Ubicación no disponible',
        message: 'No se pudo obtener la ubicación GPS. Comprueba que el GPS está activado y los permisos concedidos.',
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
      return;
    }

    setState(() {
      _isChanging = true;
    });

    // Disparar evento de cambio de vehículo
    if (mounted) {
      context.read<RegistroHorarioBloc>().add(
            CambiarVehiculo(
              nuevoVehiculoId: _vehiculoSeleccionado!.id,
              latitud: _posicion!.latitude,
              longitud: _posicion!.longitude,
              precisionGps: _posicion!.accuracy,
            ),
          );

      // Cerrar diálogo
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: SafeArea(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
          padding: const EdgeInsets.all(AppSizes.paddingLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CambiarVehiculoHeader(),
              const SizedBox(height: 20),
              VehiculoActualResumen(vehiculo: widget.vehiculoActual),
              const SizedBox(height: AppSizes.spacingMedium),
              Expanded(
                child: VehiculosDisponiblesContenido(
                  isLoading: _isLoading,
                  error: _error,
                  vehiculos: _vehiculos,
                  seleccionadoId: _vehiculoSeleccionado?.id,
                  onSeleccionar: (v) => setState(() => _vehiculoSeleccionado = v),
                ),
              ),
              const SizedBox(height: AppSizes.spacingMedium),
              CambiarVehiculoBotones(
                isChanging: _isChanging,
                onCancelar: () => Navigator.of(context).pop(),
                onConfirmar: _confirmarCambio,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
