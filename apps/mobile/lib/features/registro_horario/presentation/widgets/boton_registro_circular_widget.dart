import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/professional_confirm_dialog.dart';
import '../../../../core/widgets/dialogs/professional_result_dialog.dart';
import '../bloc/registro_horario_state.dart';
import 'fichaje/anillo_fichaje.dart';
import 'indicador_precision_gps.dart';

/// Sin GPS (garajes, emulador...) se ficha igualmente con coordenadas null
typedef OnFichar = void Function(double? lat, double? lon, double? precision, String? observaciones);

/// Botón de fichaje: anillo de progreso, botón circular y chip de GPS
///
/// Obtiene la ubicación al abrirse; sin GPS permite fichar tras confirmarlo.
class BotonRegistroCircularWidget extends StatefulWidget {
  const BotonRegistroCircularWidget({
    required this.estadoActual,
    required this.onFichar,
    this.progreso,
    this.colorProgreso = AppColors.success,
    this.pie,
    super.key,
  });

  final EstadoFichaje estadoActual;
  final OnFichar onFichar;

  /// Progreso de la jornada (0..1) dibujado en el anillo
  final double? progreso;
  final Color colorProgreso;

  /// Texto bajo el anillo (salida prevista / exceso)
  final Widget? pie;

  @override
  State<BotonRegistroCircularWidget> createState() =>
      _BotonRegistroCircularWidgetState();
}

class _BotonRegistroCircularWidgetState
    extends State<BotonRegistroCircularWidget> {
  Position? _currentPosition;
  bool _isLoadingLocation = false;

  @override
  void initState() {
    super.initState();
    _obtenerUbicacion();
  }

  /// Obtiene la ubicación GPS actual con permisos
  Future<void> _obtenerUbicacion() async {
    setState(() => _isLoadingLocation = true);

    try {
      // Verificar permisos
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (mounted) {
          await showProfessionalResultDialog(
            context,
            title: 'Permisos Requeridos',
            message: 'Se necesitan permisos de ubicación para registrar tu fichaje. '
                'Por favor, actívalos en la configuración.',
            icon: Icons.location_off,
            iconColor: AppColors.warning,
          );
        }
        setState(() => _isLoadingLocation = false);
        return;
      }

      // Obtener ubicación actual con máxima precisión
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 15), // Dar tiempo al GPS para mejorar
        ),
      );

      if (mounted) {
        setState(() {
          _currentPosition = position;
          _isLoadingLocation = false;
        });
      }
    } catch (e) {
      if (mounted) {
        await showProfessionalResultDialog(
          context,
          title: 'Error de Ubicación',
          message:
              'No se pudo obtener tu ubicación GPS. Verifica que el GPS esté activado e intenta nuevamente.',
          icon: Icons.error_outline,
          iconColor: AppColors.error,
        );
        setState(() => _isLoadingLocation = false);
      }
    }
  }

  /// Maneja el tap del botón circular
  Future<void> _onTapBoton() async {
    if (_isLoadingLocation) {
      return;
    }
    if (_currentPosition == null) {
      await _ficharSinUbicacion();
      return;
    }

    // La confirmación la hace la página: hoja "Iniciar turno" en la
    // entrada y diálogo "Finalizar jornada" (resumen + traslados) en la salida
    widget.onFichar(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      _currentPosition!.accuracy,
      null,
    );
  }

  /// Sin GPS se permite fichar tras confirmarlo; queda anotado en el registro
  Future<void> _ficharSinUbicacion() async {
    final bool? confirmado = await showProfessionalConfirmDialog(
      context,
      title: 'Fichar sin ubicación',
      message: 'No se ha podido obtener tu ubicación GPS. '
          'El fichaje se registrará sin coordenadas y quedará anotado.',
      confirmLabel: 'Continuar',
      cancelLabel: 'Cancelar',
      icon: Icons.gps_off,
      iconColor: AppColors.warning,
    );
    if (confirmado == true) {
      widget.onFichar(null, null, null, 'Fichaje sin ubicación GPS');
    }
  }

  @override
  Widget build(BuildContext context) {
    final Position? posicion = _currentPosition;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AnilloFichaje(
          progreso: widget.progreso,
          color: widget.colorProgreso,
          child: BotonFichajeCircular(
            enTurno: widget.estadoActual == EstadoFichaje.dentro,
            ubicando: _isLoadingLocation,
            onTap: _onTapBoton,
          ),
        ),
        if (widget.pie != null) ...<Widget>[
          const SizedBox(height: 8),
          widget.pie!,
        ],
        const SizedBox(height: 16),
        IndicadorPrecisionGps(
          ubicando: _isLoadingLocation,
          precision: posicion?.accuracy,
          onReintentar: _obtenerUbicacion,
        ),
      ],
    );
  }
}
