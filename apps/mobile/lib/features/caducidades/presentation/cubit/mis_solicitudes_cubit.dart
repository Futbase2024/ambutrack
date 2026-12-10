import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/caducidades_repository.dart';

/// Estado de "Mis solicitudes" de reposición
class MisSolicitudesState extends Equatable {
  const MisSolicitudesState({
    this.cargando = true,
    this.solicitudes = const <SolicitudReposicionEntity>[],
    this.error,
  });

  final bool cargando;
  final List<SolicitudReposicionEntity> solicitudes;
  final String? error;

  @override
  List<Object?> get props => <Object?>[cargando, solicitudes, error];
}

/// Solicitudes de reposición del usuario con su estado; permite anular las pendientes
class MisSolicitudesCubit extends Cubit<MisSolicitudesState> {
  MisSolicitudesCubit({required CaducidadesRepository repository, required this.usuarioId})
    : _repository = repository,
      super(const MisSolicitudesState());

  final CaducidadesRepository _repository;
  final String usuarioId;

  Future<void> cargar() async {
    try {
      final List<SolicitudReposicionEntity> lista = await _repository.getMisSolicitudes(usuarioId);
      emit(MisSolicitudesState(cargando: false, solicitudes: lista));
    } catch (e) {
      debugPrint('❌ MisSolicitudesCubit: $e');
      emit(MisSolicitudesState(cargando: false, error: ErrorMapper.mensaje(e, accion: 'cargar tus solicitudes')));
    }
  }

  /// Anula una solicitud pendiente. Devuelve el mensaje de error o null si fue bien
  Future<String?> anular(String solicitudId) async {
    try {
      await _repository.anularSolicitud(solicitudId);
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ MisSolicitudesCubit.anular: $e');
      return ErrorMapper.mensaje(e, accion: 'anular la solicitud');
    }
  }
}
