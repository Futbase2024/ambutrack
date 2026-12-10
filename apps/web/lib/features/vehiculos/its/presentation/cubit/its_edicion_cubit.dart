import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/vehiculos/its/domain/repositories/its_repository.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_edicion_state.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_flota_cubit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Certificado elegido en el formulario (pendiente de subir)
class ItsCertificadoNuevo {
  const ItsCertificadoNuevo({required this.bytes, required this.nombre});

  final Uint8List bytes;
  final String nombre;
}

/// Guarda una ITS: sube el certificado, ajusta el intervalo del vehículo y crea/actualiza el registro
class ItsEdicionCubit extends Cubit<ItsEdicionState> {
  ItsEdicionCubit(this._repository) : super(const ItsEdicionState());

  final ItsRepository _repository;

  Future<void> guardar({
    required VehiculoItsEntity its,
    required bool esNuevo,
    ItsCertificadoNuevo? certificado,
    int? nuevoIntervaloMeses,
  }) async {
    emit(const ItsEdicionState(fase: ItsEdicionFase.guardando));
    try {
      VehiculoItsEntity registro = its;
      if (certificado != null) {
        final String path = await _repository.subirDocumento(
          vehiculoId: its.vehiculoId,
          bytes: certificado.bytes,
          nombreFichero: certificado.nombre,
        );
        registro = registro.copyWith(documentoPath: path);
      }
      if (nuevoIntervaloMeses != null) {
        await _repository.actualizarIntervalo(vehiculoId: its.vehiculoId, meses: nuevoIntervaloMeses);
      }
      await (esNuevo ? _repository.create(registro) : _repository.update(registro));
      debugPrint('✅ ItsEdicionCubit: ITS guardada (${esNuevo ? 'alta' : 'edición'})');
      emit(const ItsEdicionState(fase: ItsEdicionFase.guardada));
    } catch (e) {
      emit(ItsEdicionState(fase: ItsEdicionFase.error, error: itsMensajeError(e)));
    }
  }
}
