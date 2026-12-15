import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/preparador_importacion_personal.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/repositories/importacion_personal_repository.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/cubit/importacion_personal_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Pantalla "Importar personal": leer el listado, revisar fila a fila y grabar lo marcado
class ImportacionPersonalCubit extends Cubit<ImportacionPersonalState> {
  ImportacionPersonalCubit(this._repository) : super(const ImportacionPersonalState());

  final ImportacionPersonalRepository _repository;
  final PreparadorImportacionPersonal _preparador = const PreparadorImportacionPersonal();

  /// Filas tal como se leyeron (con las correcciones del usuario)
  List<FilaListadoPersonal> _leidas = const <FilaListadoPersonal>[];

  /// Límites del servicio de lectura
  static const int maxBytesPdf = 20 * 1024 * 1024;
  static const int maxBytesImagen = 5 * 1024 * 1024;

  Future<void> iniciar() async {
    try {
      final List<PersonalExistenteEntity> existentes = await _repository.getExistentes();
      emit(state.copyWith(operacion: OperacionImportacionPersonal.ninguna, existentes: existentes));
    } on Exception catch (e) {
      debugPrint('❌ ImportacionPersonalCubit.iniciar: $e');
      emit(state.copyWith(operacion: OperacionImportacionPersonal.ninguna, error: e.toString()));
    }
  }

  Future<void> leerDocumento(DocumentoListadoPersonal documento) async {
    if (state.ocupado || state.existentes == null) {
      return;
    }
    final bool esPdf = documento.mediaType == 'application/pdf';
    if (documento.bytes.length > (esPdf ? maxBytesPdf : maxBytesImagen)) {
      emit(state.copyWith(error: esPdf ? 'El PDF pasa de 20 MB.' : 'La imagen pasa de 5 MB: usa una captura.'));
      return;
    }
    emit(state.copyWith(operacion: OperacionImportacionPersonal.leyendo, archivoNombre: documento.nombre));
    try {
      final LecturaListadoPersonalEntity lectura = await _repository.leerDocumento(documento);
      if (lectura.filas.isEmpty) {
        final String avisos = lectura.avisos.isEmpty ? '' : '\n\n${lectura.avisos.join('\n')}';
        emit(
          state.copyWith(
            operacion: OperacionImportacionPersonal.ninguna,
            error: 'No se encontró ningún trabajador en el documento.$avisos',
          ),
        );
        return;
      }
      _leidas = lectura.filas;
      final List<FilaRevision> filas = _preparador.preparar(_leidas, state.existentes!);
      debugPrint('✅ ImportacionPersonalCubit: ${filas.length} filas leídas');
      emit(
        state.copyWith(
          operacion: OperacionImportacionPersonal.ninguna,
          avisosLectura: lectura.avisos,
          filas: filas,
          seleccion: PreparadorImportacionPersonal.seleccionPorDefecto(filas),
          filtro: FiltroImportacionPersonal.todas,
          busqueda: '',
        ),
      );
    } on Exception catch (e) {
      debugPrint('❌ ImportacionPersonalCubit.leerDocumento: $e');
      emit(state.copyWith(operacion: OperacionImportacionPersonal.ninguna, error: e.toString()));
    }
  }

  void alternar(int indice) {
    final FilaRevision? fila = _fila(indice);
    if (fila == null || !fila.seleccionable) {
      return;
    }
    final Set<int> seleccion = <int>{...state.seleccion};
    if (!seleccion.remove(indice)) {
      seleccion.add(indice);
    }
    emit(state.copyWith(seleccion: seleccion));
  }

  /// Marca o desmarca todas las filas visibles que se pueden importar
  void marcarVisibles({required bool marcar}) {
    final Set<int> seleccion = <int>{...state.seleccion};
    for (final FilaRevision f in state.visibles.where((FilaRevision f) => f.seleccionable)) {
      if (marcar) {
        seleccion.add(f.indice);
      } else {
        seleccion.remove(f.indice);
      }
    }
    emit(state.copyWith(seleccion: seleccion));
  }

  void cambiarFiltro(FiltroImportacionPersonal filtro) => emit(state.copyWith(filtro: filtro));

  void buscar(String texto) => emit(state.copyWith(busqueda: texto));

  /// Sustituye los datos de una fila corregida a mano y vuelve a compararla
  void editarFila(int indice, FilaListadoPersonal corregida) {
    if (indice < 0 || indice >= _leidas.length || state.existentes == null) {
      return;
    }
    _leidas = <FilaListadoPersonal>[..._leidas]..[indice] = corregida.copyWith(dudosa: false);
    final List<FilaRevision> filas = _preparador.preparar(_leidas, state.existentes!);
    final Set<int> seleccionables = <int>{
      for (final FilaRevision f in filas)
        if (f.seleccionable) f.indice,
    };
    final Set<int> seleccion = state.seleccion.intersection(seleccionables);
    if (seleccionables.contains(indice)) {
      seleccion.add(indice);
    }
    emit(state.copyWith(filas: filas, seleccion: seleccion));
  }

  Future<void> importar() async {
    final List<PersonaImportarEntity> personas =
        state.marcadas.map((FilaRevision f) => f.aPersona()).toList();
    if (personas.isEmpty || state.ocupado) {
      return;
    }
    emit(state.copyWith(operacion: OperacionImportacionPersonal.importando));
    try {
      final ResultadoImportacionPersonal resultado = await _repository.importar(personas);
      debugPrint('✅ ImportacionPersonalCubit: ${resultado.creados} creados, ${resultado.completados} completados');
      emit(state.copyWith(operacion: OperacionImportacionPersonal.importada, resultado: resultado));
    } on Exception catch (e) {
      debugPrint('❌ ImportacionPersonalCubit.importar: $e');
      emit(state.copyWith(operacion: OperacionImportacionPersonal.ninguna, error: e.toString()));
    }
  }

  FilaRevision? _fila(int indice) {
    for (final FilaRevision f in state.filas) {
      if (f.indice == indice) {
        return f;
      }
    }
    return null;
  }
}
