import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../features/registro_horario/presentation/bloc/registro_horario_bloc.dart';
import '../../features/registro_horario/presentation/bloc/registro_horario_state.dart';

/// Decide si el seguimiento GPS debe estar activo.
///
/// Con la jornada fichada ("dentro"), sesión iniciada y sin haber detectado
/// que el usuario no tiene vehículo hoy. Una vez activo sigue en segundo
/// plano; solo se ARRANCA con la app en primer plano (ver [GpsTrackingService]).
@visibleForTesting
bool debeEnviarGps({
  required bool fichado,
  required bool autenticado,
  required bool sinVehiculo,
}) =>
    fichado && autenticado && !sinVehiculo;

/// Estado de fichaje a partir del estado del [RegistroHorarioBloc].
/// Devuelve `null` si el estado no informa del fichaje (cargando, error...).
@visibleForTesting
EstadoFichaje? estadoFichajeDe(RegistroHorarioState state) {
  return switch (state) {
    RegistroHorarioLoaded(:final EstadoFichaje estadoActual) => estadoActual,
    RegistroHorarioLoadedWithContext(:final EstadoFichaje estadoActual) => estadoActual,
    _ => null,
  };
}

/// Error del servidor que indica que el usuario no tiene vehículo en su turno
@visibleForTesting
bool esErrorSinVehiculo(Object error) {
  final String msg = error.toString();
  return msg.contains('P0002') || msg.contains('vehículo asignado');
}

/// Envía periódicamente (cada minuto) la posición del vehículo mientras la
/// tripulación tiene la jornada fichada, también con la app en segundo plano.
///
/// - Android: servicio en primer plano con notificación fija mientras dura.
/// - iOS: actualizaciones en segundo plano con el permiso "mientras se usa"
///   (indicador azul en la barra de estado); no pide el permiso "Siempre".
///
/// El seguimiento solo se arranca con la app abierta (Android no permite
/// iniciar el servicio de ubicación desde segundo plano). Si la app se cierra
/// del todo, se deja de enviar hasta que se vuelva a abrir.
///
/// El vehículo NO se envía: el servidor (`fn_registrar_ubicacion`) lo deduce
/// del turno de hoy del usuario, de modo que nadie puede enviar posiciones
/// de otra ambulancia.
class GpsTrackingService {
  GpsTrackingService({
    required RegistroHorarioBloc registroHorarioBloc,
    UbicacionesVehiculoDataSource? dataSource,
    this.intervalo = const Duration(minutes: 1),
  })  : _registroBloc = registroHorarioBloc,
        _dataSource = dataSource ?? UbicacionesVehiculoDataSourceFactory.createSupabase();

  final RegistroHorarioBloc _registroBloc;
  final UbicacionesVehiculoDataSource _dataSource;

  /// Cada cuánto se envía la posición
  final Duration intervalo;

  /// Metros mínimos entre lecturas del GPS (ahorra batería parado)
  static const int _distanciaMinimaMetros = 25;

  StreamSubscription<RegistroHorarioState>? _registroSub;
  StreamSubscription<Position>? _posicionSub;
  Timer? _timer;
  Position? _ultima;
  bool _fichado = false;
  bool _enPrimerPlano = true;
  bool _autenticado = false;
  bool _sinVehiculo = false;
  bool _enviando = false;
  bool _arrancando = false;

  /// El permiso de ubicación solo se pide una vez por sesión (no insistir)
  bool _permisoSolicitado = false;

  bool get activo => _timer != null;

  /// Empieza a escuchar el fichaje (llamar una vez al arrancar la app)
  void iniciar() {
    _registroSub ??= _registroBloc.stream.listen(_onRegistro);
    _onRegistro(_registroBloc.state);
  }

  /// Sesión iniciada o cerrada
  void setAutenticado({required bool value}) {
    _autenticado = value;
    if (!value) {
      _sinVehiculo = false;
      _permisoSolicitado = false;
    }
    _evaluar();
  }

  /// App en primer plano o en segundo plano. No detiene el seguimiento:
  /// solo permite arrancarlo si estaba pendiente.
  void setPrimerPlano({required bool value}) {
    _enPrimerPlano = value;
    _evaluar();
  }

  void _onRegistro(RegistroHorarioState state) {
    final EstadoFichaje? estado = estadoFichajeDe(state);
    if (estado == null) {
      return;
    }
    final bool fichado = estado == EstadoFichaje.dentro;
    if (fichado != _fichado) {
      // Un nuevo fichaje puede traer un turno con vehículo: se reintenta
      _sinVehiculo = false;
    }
    _fichado = fichado;
    _evaluar();
  }

  void _evaluar() {
    final bool debe = debeEnviarGps(
      fichado: _fichado,
      autenticado: _autenticado,
      sinVehiculo: _sinVehiculo,
    );
    if (debe && !activo && _enPrimerPlano && !_arrancando) {
      unawaited(_arrancar());
    } else if (!debe && activo) {
      unawaited(_detener());
    }
  }

  Future<void> _arrancar() async {
    _arrancando = true;
    try {
      if (!await _tienePermiso()) {
        debugPrint('⚠️ [GPS] Sin permiso o GPS desactivado; se reintentará al volver a la app');
        return;
      }
      // Las condiciones pueden haber cambiado mientras se pedía el permiso
      if (!debeEnviarGps(fichado: _fichado, autenticado: _autenticado, sinVehiculo: _sinVehiculo)) {
        return;
      }
      debugPrint('📍 [GPS] Seguimiento iniciado (cada ${intervalo.inSeconds}s, también en segundo plano)');
      _posicionSub = Geolocator.getPositionStream(locationSettings: _ajustesSegundoPlano()).listen(
        (Position p) => _ultima = p,
        onError: (Object e) => debugPrint('❌ [GPS] Error en el flujo de posiciones: $e'),
      );
      _timer = Timer.periodic(intervalo, (_) => unawaited(_enviar()));
      unawaited(_enviar());
    } finally {
      _arrancando = false;
    }
  }

  Future<void> _detener() async {
    debugPrint('📍 [GPS] Seguimiento detenido');
    _timer?.cancel();
    _timer = null;
    _ultima = null;
    await _posicionSub?.cancel();
    _posicionSub = null;
  }

  LocationSettings _ajustesSegundoPlano() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        distanceFilter: _distanciaMinimaMetros,
        intervalDuration: const Duration(seconds: 30),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'EmerTrack · Jornada en curso',
          notificationText: 'Enviando la posición de la ambulancia al centro de coordinación',
          notificationChannelName: 'Seguimiento GPS',
          notificationIcon: AndroidResource(name: 'ic_launcher', defType: 'mipmap'),
          setOngoing: true,
          enableWakeLock: true,
        ),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        distanceFilter: _distanciaMinimaMetros,
        activityType: ActivityType.automotiveNavigation,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    }
    return const LocationSettings(distanceFilter: _distanciaMinimaMetros);
  }

  Future<bool> _tienePermiso() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return false;
    }
    LocationPermission permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied && !_permisoSolicitado) {
      _permisoSolicitado = true;
      permiso = await Geolocator.requestPermission();
    }
    return permiso == LocationPermission.always || permiso == LocationPermission.whileInUse;
  }

  Future<void> _enviar() async {
    if (_enviando) {
      return;
    }
    _enviando = true;
    try {
      // Parado no llegan lecturas nuevas (filtro de distancia): la última sigue valiendo
      final Position p = _ultima ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 20),
            ),
          );
      await _dataSource.registrar(
        latitud: p.latitude,
        longitud: p.longitude,
        velocidadKmh: p.speed >= 0 ? p.speed * 3.6 : null,
        precisionMetros: p.accuracy >= 0 ? p.accuracy : null,
        direccionGrados: p.heading >= 0 ? p.heading : null,
      );
    } catch (e) {
      if (esErrorSinVehiculo(e)) {
        debugPrint('ℹ️ [GPS] Sin vehículo en el turno de hoy; se pausa el seguimiento');
        _sinVehiculo = true;
        _evaluar();
      } else {
        debugPrint('❌ [GPS] Error al enviar la posición: $e');
      }
    } finally {
      _enviando = false;
    }
  }

  Future<void> dispose() async {
    await _detener();
    await _registroSub?.cancel();
    _registroSub = null;
  }
}
