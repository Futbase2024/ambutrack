import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/constructor_propuesta.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/cuadrante_excel_parser.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/emparejador_personal.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/lectura_imagen_a_hoja.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/repositories/importacion_cuadrante_repository.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/traductor_codigos.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/vehiculo_habitual.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Asistente "Importar mes": Excel → personas → vista previa → RPC.
///
/// Se registra a mano en `initializeDependencies()`.
class ImportacionCuadranteCubit extends Cubit<ImportacionCuadranteState> {
  ImportacionCuadranteCubit(this._repository, {DateTime? hoy}) : super(_estadoInicial(hoy ?? DateTime.now()));

  final ImportacionCuadranteRepository _repository;
  final CuadranteExcelParser _parser = const CuadranteExcelParser();
  List<int>? _bytes;

  /// Por defecto, el mes siguiente
  static ImportacionCuadranteState _estadoInicial(DateTime hoy) {
    final DateTime siguiente = DateTime(hoy.year, hoy.month + 1);
    return ImportacionCuadranteState(anio: siguiente.year, mes: siguiente.month);
  }

  Future<void> iniciar() async {
    try {
      final DatosImportacionCuadrante datos = await _repository.getDatosReferencia();
      emit(state.copyWith(datos: datos, operacion: OperacionImportacion.ninguna));
    } on Exception catch (e) {
      debugPrint('❌ ImportacionCuadranteCubit.iniciar: $e');
      emit(state.copyWith(operacion: OperacionImportacion.ninguna, error: 'No se pudieron cargar los datos: $e'));
    }
  }

  void seleccionarArchivo(String nombre, List<int> bytes) {
    try {
      final List<String> hojas = _parser.nombresHojas(bytes);
      _bytes = bytes;
      final String hoja = hojas.firstWhere(
        (String h) => h.trim().toUpperCase() == CuadranteExcelParser.hojaPorDefecto,
        orElse: () => hojas.first,
      );
      emit(state.copyWith(archivoNombre: nombre, hojas: hojas, imagenes: const <ImagenCuadrante>[]));
      cambiarHoja(hoja);
    } on CuadranteFormatoException catch (e) {
      emit(state.copyWith(archivoNombre: nombre, hojas: const <String>[], limpiarHoja: true, error: e.mensaje));
    }
  }

  void cambiarHoja(String nombre) {
    final List<int>? bytes = _bytes;
    if (bytes == null) {
      return;
    }
    try {
      _aplicarHoja(_parser.parse(bytes, hoja: nombre));
    } on CuadranteFormatoException catch (e) {
      emit(state.copyWith(hojaSeleccionada: nombre, limpiarHoja: true, limpiarPropuesta: true, error: e.mensaje));
    }
  }

  /// Lee el cuadrante de una o dos fotos con IA (edge function); no graba nada
  Future<void> leerFotos(List<ImagenCuadrante> imagenes) async {
    if (imagenes.isEmpty || state.ocupado) {
      return;
    }
    if (imagenes.any((ImagenCuadrante i) => i.bytes.length > maxBytesImagen)) {
      emit(state.copyWith(error: 'La imagen pasa de 5 MB: usa una captura de pantalla o reduce la foto.'));
      return;
    }
    _bytes = null;
    emit(
      state.copyWith(
        operacion: OperacionImportacion.leyendoFoto,
        imagenes: imagenes,
        archivoNombre: imagenes.map((ImagenCuadrante i) => i.nombre ?? 'foto').join(' + '),
        hojas: const <String>[],
        limpiarHoja: true,
        limpiarPropuesta: true,
      ),
    );
    try {
      final LecturaImagenCuadranteEntity lectura = await _repository.leerImagenes(imagenes);
      emit(state.copyWith(operacion: OperacionImportacion.ninguna));
      final HojaCuadrante hoja = const LecturaImagenAHoja().convertir(lectura);
      if (hoja.filas.isEmpty) {
        final String avisos = lectura.avisos.isEmpty ? '' : '\n\n${lectura.avisos.join('\n')}';
        emit(state.copyWith(error: 'No se encontró ningún trabajador con turnos en la imagen.$avisos'));
        return;
      }
      _aplicarHoja(hoja);
    } on Exception catch (e) {
      debugPrint('❌ ImportacionCuadranteCubit.leerFotos: $e');
      emit(state.copyWith(operacion: OperacionImportacion.ninguna, error: e.toString()));
    }
  }

  /// Límite de la API por imagen
  static const int maxBytesImagen = 5 * 1024 * 1024;

  void _aplicarHoja(HojaCuadrante hoja) {
    final Map<int, ResultadoEmparejamiento> sugerencias = _emparejar(hoja);
    emit(
      state.copyWith(
        hojaSeleccionada: hoja.nombreHoja,
        hoja: hoja,
        anio: hoja.anio,
        mes: hoja.mes,
        sugerencias: sugerencias,
        seleccion: <int, String>{
          for (final MapEntry<int, ResultadoEmparejamiento> e in sugerencias.entries)
            if (e.value.personalId != null) e.key: e.value.personalId!,
        },
        asignaciones: const <String, CeldaTraducida>{},
        vehiculos: const <String, String>{},
        vehiculosPropuestos: const <String>{},
        limpiarPropuesta: true,
      ),
    );
  }

  Map<int, ResultadoEmparejamiento> _emparejar(HojaCuadrante hoja) {
    final DatosImportacionCuadrante? datos = state.datos;
    if (datos == null) {
      return const <int, ResultadoEmparejamiento>{};
    }
    final EmparejadorPersonal emparejador = EmparejadorPersonal(
      personal: datos.personal
          .where((PersonaImportableEntity p) => p.activo)
          .map((PersonaImportableEntity p) => PersonaCandidata(id: p.id, nombreCompleto: p.nombreCompleto))
          .toList(),
      alias: datos.alias,
    );
    return <int, ResultadoEmparejamiento>{
      for (final FilaCuadrante f in hoja.filas) f.filaExcel: emparejador.emparejar(f.nombre),
    };
  }

  void cambiarMes(int delta) {
    final DateTime nuevo = DateTime(state.anio, state.mes + delta);
    emit(state.copyWith(anio: nuevo.year, mes: nuevo.month, limpiarPropuesta: true));
  }

  /// [personalId] null = ignorar la fila
  void elegirPersona(int filaExcel, String? personalId) {
    final Map<int, String> seleccion = Map<int, String>.of(state.seleccion);
    if (personalId == null) {
      seleccion.remove(filaExcel);
    } else {
      seleccion[filaExcel] = personalId;
    }
    emit(state.copyWith(seleccion: seleccion, limpiarPropuesta: true));
  }

  void asignarCodigo(String codigo, CeldaTraducida destino) {
    final Map<String, CeldaTraducida> asignaciones = <String, CeldaTraducida>{...state.asignaciones, codigo: destino};
    emit(state.copyWith(asignaciones: asignaciones, propuesta: _construir(asignaciones)));
  }

  Future<void> irAPaso(PasoImportacion paso) async {
    if (paso == PasoImportacion.vehiculos) {
      return _prepararVehiculos();
    }
    if (paso != PasoImportacion.vistaPrevia) {
      emit(state.copyWith(paso: paso));
      return;
    }
    final PropuestaImportacion? propuesta = _construir(state.asignaciones);
    emit(state.copyWith(paso: paso, propuesta: propuesta, operacion: OperacionImportacion.cargando));
    try {
      final Map<String, int> existentes = await _repository.contarTurnosMes(
        anio: state.anio,
        mes: state.mes,
        personalIds: propuesta?.personalIds ?? const <String>[],
      );
      emit(state.copyWith(turnosExistentes: existentes, operacion: OperacionImportacion.ninguna));
    } on Exception catch (e) {
      emit(state.copyWith(operacion: OperacionImportacion.ninguna, error: 'No se pudieron consultar los turnos: $e'));
    }
  }

  /// Propone a cada persona con turnos el vehículo que más ha llevado antes
  Future<void> _prepararVehiculos() async {
    final PropuestaImportacion? propuesta = _construir(state.asignaciones);
    emit(
      state.copyWith(paso: PasoImportacion.vehiculos, propuesta: propuesta, operacion: OperacionImportacion.cargando),
    );
    final List<String> personas = state.personasConTurnos;
    try {
      final DateTime inicioMes = DateTime(state.anio, state.mes);
      final List<TurnoVehiculoEntity> turnos = await _repository.getTurnosConVehiculo(
        personalIds: personas,
        desde: inicioMes.subtract(const Duration(days: CalculadorVehiculoHabitual.diasHistorial)),
        hasta: DateTime(state.anio, state.mes + 1),
      );
      final Map<String, VehiculoHabitual> habituales = const CalculadorVehiculoHabitual().calcular(turnos);
      final Map<String, String> vehiculos = Map<String, String>.of(state.vehiculos);
      for (final String id in personas) {
        final VehiculoHabitual? h = habituales[id];
        if (!state.vehiculosPropuestos.contains(id) && h != null && _vehiculoUsable(h.idVehiculo)) {
          vehiculos[id] = h.idVehiculo;
        }
      }
      emit(
        state.copyWith(
          operacion: OperacionImportacion.ninguna,
          habituales: habituales,
          vehiculos: vehiculos,
          vehiculosPropuestos: <String>{...state.vehiculosPropuestos, ...personas},
        ),
      );
    } on Exception catch (e) {
      debugPrint('❌ ImportacionCuadranteCubit._prepararVehiculos: $e');
      emit(state.copyWith(operacion: OperacionImportacion.ninguna, error: 'No se pudo consultar el historial: $e'));
    }
  }

  /// Los vehículos de baja no se proponen
  bool _vehiculoUsable(String idVehiculo) =>
      state.datos?.vehiculos.any((VehiculoImportableEntity v) => v.id == idVehiculo && !v.deBaja) ?? false;

  /// Cambia el vehículo de una persona (null = sin vehículo)
  void elegirVehiculo(String personalId, String? idVehiculo) {
    final Map<String, String> vehiculos = Map<String, String>.of(state.vehiculos);
    if (idVehiculo == null) {
      vehiculos.remove(personalId);
    } else {
      vehiculos[personalId] = idVehiculo;
    }
    emit(state.copyWith(vehiculos: vehiculos));
  }

  PropuestaImportacion? _construir(Map<String, CeldaTraducida> asignaciones) {
    final HojaCuadrante? hoja = state.hoja;
    final DatosImportacionCuadrante? datos = state.datos;
    if (hoja == null || datos == null) {
      return null;
    }
    return const ConstructorPropuesta().construir(
      hoja: hoja,
      anio: state.anio,
      mes: state.mes,
      emparejamientos: state.seleccion,
      traductor: traductorDe(datos, asignaciones),
    );
  }

  static TraductorCodigos traductorDe(DatosImportacionCuadrante datos, Map<String, CeldaTraducida> asignaciones) {
    return TraductorCodigos(
      plantillasPorCodigo: <String, String>{for (final CodigoCuadranteEntity c in datos.codigosTurno) c.codigo: c.id},
      ausenciasPorCodigo: <String, String>{for (final CodigoCuadranteEntity c in datos.codigosAusencia) c.codigo: c.id},
      asignacionesManuales: asignaciones,
    );
  }

  Future<void> importar() async {
    final PropuestaImportacion? propuesta = state.propuesta;
    if (propuesta == null || propuesta.tieneDesconocidas || state.ocupado) {
      return;
    }
    emit(state.copyWith(operacion: OperacionImportacion.importando));
    try {
      final ResultadoImportacionCuadrante resultado = await _repository.importar(_solicitud(propuesta));
      emit(state.copyWith(operacion: OperacionImportacion.importada, resultado: resultado));
    } on Exception catch (e) {
      debugPrint('❌ ImportacionCuadranteCubit.importar: $e');
      emit(state.copyWith(operacion: OperacionImportacion.ninguna, error: e.toString()));
    }
  }

  SolicitudImportacionCuadrante _solicitud(PropuestaImportacion propuesta) {
    return SolicitudImportacionCuadrante(
      anio: propuesta.anio,
      mes: propuesta.mes,
      archivoNombre: state.archivoNombre,
      hoja: state.hojaSeleccionada,
      personalIds: propuesta.personalIds,
      turnos: propuesta.turnos
          .map((TurnoPropuesto t) => t.toRpcJson(idVehiculo: state.vehiculos[t.personalId]))
          .toList(),
      ausencias: propuesta.ausencias.map((AusenciaPropuesta a) => a.toRpcJson()).toList(),
      alias: _aliasNuevos(),
    );
  }

  /// Nombres emparejados a mano o por aproximación: se recuerdan para el mes siguiente
  List<Map<String, dynamic>> _aliasNuevos() {
    final List<Map<String, dynamic>> alias = <Map<String, dynamic>>[];
    for (final FilaCuadrante f in state.hoja?.filas ?? const <FilaCuadrante>[]) {
      final String? id = state.seleccion[f.filaExcel];
      final ResultadoEmparejamiento? sugerencia = state.sugerencias[f.filaExcel];
      final bool yaConocido =
          sugerencia != null &&
          sugerencia.personalId == id &&
          (sugerencia.metodo == MetodoEmparejamiento.exacto || sugerencia.metodo == MetodoEmparejamiento.alias);
      if (id != null && !yaConocido) {
        alias.add(<String, dynamic>{'alias': EmparejadorPersonal.normalizar(f.nombre), 'id_personal': id});
      }
    }
    return alias;
  }
}
