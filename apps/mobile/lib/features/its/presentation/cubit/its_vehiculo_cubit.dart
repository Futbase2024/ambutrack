import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/its_repository.dart';

/// Certificado elegido en el formulario (foto o PDF)
class ItsAdjunto extends Equatable {
  const ItsAdjunto({required this.bytes, required this.nombre});

  final Uint8List bytes;
  final String nombre;

  @override
  List<Object?> get props => <Object?>[nombre, bytes.length];
}

class ItsVehiculoState extends Equatable {
  const ItsVehiculoState({
    this.carga = CargaJefatura.cargando,
    this.estado,
    this.historial = const <VehiculoItsEntity>[],
    this.guardando = false,
    this.error,
  });

  final CargaJefatura carga;

  /// Situación actual (última ITS, días restantes, intervalo)
  final ItsEstadoVehiculoEntity? estado;

  /// Inspecciones del vehículo, la más reciente primero
  final List<VehiculoItsEntity> historial;
  final bool guardando;
  final String? error;

  int get intervaloMeses => estado?.itsIntervaloMeses ?? 24;

  ItsVehiculoState copyWith({
    CargaJefatura? carga,
    ItsEstadoVehiculoEntity? estado,
    List<VehiculoItsEntity>? historial,
    bool? guardando,
    String? error,
  }) {
    return ItsVehiculoState(
      carga: carga ?? this.carga,
      estado: estado ?? this.estado,
      historial: historial ?? this.historial,
      guardando: guardando ?? this.guardando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, estado, historial, guardando, error];
}

/// ITS de un vehículo: estado, historial, alta/edición e intervalo de renovación
class ItsVehiculoCubit extends Cubit<ItsVehiculoState> {
  ItsVehiculoCubit(this._repository) : super(const ItsVehiculoState());

  final ItsRepository _repository;
  String? _vehiculoId;

  Future<void> cargar(String vehiculoId) async {
    _vehiculoId = vehiculoId;
    try {
      final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
        _repository.getEstadoVehiculo(vehiculoId),
        _repository.getHistorial(vehiculoId),
      ]);
      emit(
        ItsVehiculoState(
          carga: CargaJefatura.listo,
          estado: r[0] as ItsEstadoVehiculoEntity?,
          historial: r[1]! as List<VehiculoItsEntity>,
        ),
      );
    } catch (e) {
      debugPrint('❌ [ItsVehiculoCubit] Error al cargar $vehiculoId: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar la ITS del vehículo.'));
    }
  }

  /// Crea o actualiza la ITS (sube antes el certificado si hay). Devuelve null si va bien o el error
  Future<String?> guardar(VehiculoItsEntity its, {ItsAdjunto? adjunto}) {
    return _operacion('guardar la ITS', () async {
      VehiculoItsEntity datos = its;
      if (adjunto != null) {
        final String path = await _repository.subirDocumento(
          vehiculoId: its.vehiculoId,
          bytes: adjunto.bytes,
          nombreFichero: adjunto.nombre,
        );
        datos = datos.copyWith(documentoPath: path);
      }
      await (datos.id.isEmpty ? _repository.create(datos) : _repository.update(datos));
    });
  }

  /// Cambia cada cuántos meses se renueva la ITS del vehículo
  Future<String?> actualizarIntervalo(int meses) {
    final String? id = _vehiculoId;
    if (id == null) {
      return Future<String?>.value('Vehículo no cargado');
    }
    return _operacion('cambiar el intervalo', () => _repository.actualizarIntervalo(vehiculoId: id, meses: meses));
  }

  /// URL firmada temporal del certificado
  Future<String> urlCertificado(String path) => _repository.urlDocumento(path);

  Future<String?> _operacion(String accion, Future<void> Function() hacer) async {
    emit(state.copyWith(guardando: true));
    try {
      await hacer();
      emit(state.copyWith(guardando: false));
      final String? id = _vehiculoId;
      if (id != null) {
        await cargar(id);
      }
      return null;
    } catch (e) {
      debugPrint('❌ [ItsVehiculoCubit] Error al $accion: $e');
      emit(state.copyWith(guardando: false));
      return e is VehiculoItsException ? e.mensaje : ErrorMapper.mensaje(e, accion: accion);
    }
  }
}
