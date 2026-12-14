import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/emparejador_personal.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/vehiculo_habitual.dart';
import 'package:equatable/equatable.dart';

/// Pasos del asistente
enum PasoImportacion {
  archivo('Archivo'),
  personas('Personas'),
  vehiculos('Vehículos'),
  vistaPrevia('Vista previa');

  const PasoImportacion(this.titulo);

  final String titulo;
}

/// Operación en curso o última terminada
enum OperacionImportacion { ninguna, cargando, leyendoFoto, importando, importada }

/// Estado del asistente "Importar mes"
class ImportacionCuadranteState extends Equatable {
  const ImportacionCuadranteState({
    required this.anio,
    required this.mes,
    this.paso = PasoImportacion.archivo,
    this.operacion = OperacionImportacion.cargando,
    this.datos,
    this.archivoNombre,
    this.imagenes = const <ImagenCuadrante>[],
    this.hojas = const <String>[],
    this.hojaSeleccionada,
    this.hoja,
    this.sugerencias = const <int, ResultadoEmparejamiento>{},
    this.seleccion = const <int, String>{},
    this.asignaciones = const <String, CeldaTraducida>{},
    this.turnosExistentes = const <String, int>{},
    this.habituales = const <String, VehiculoHabitual>{},
    this.vehiculos = const <String, String>{},
    this.vehiculosPropuestos = const <String>{},
    this.propuesta,
    this.resultado,
    this.error,
  });

  final PasoImportacion paso;
  final OperacionImportacion operacion;

  /// Códigos, alias y personal de la empresa
  final DatosImportacionCuadrante? datos;

  final String? archivoNombre;

  /// Fotos leídas con IA (vacío si se subió un Excel)
  final List<ImagenCuadrante> imagenes;
  final List<String> hojas;
  final String? hojaSeleccionada;
  final HojaCuadrante? hoja;
  final int anio;
  final int mes;

  /// Fila del Excel → sugerencia del emparejador
  final Map<int, ResultadoEmparejamiento> sugerencias;

  /// Fila del Excel → persona elegida (las filas sin entrada se ignoran)
  final Map<int, String> seleccion;

  /// Código desconocido → a qué se convierte (elegido en la vista previa)
  final Map<String, CeldaTraducida> asignaciones;

  /// id de personal → turnos de coordinación que ya tiene en el mes
  final Map<String, int> turnosExistentes;

  /// id de personal → vehículo que más ha llevado en sus turnos anteriores
  final Map<String, VehiculoHabitual> habituales;

  /// id de personal → vehículo para sus turnos del mes (sin entrada = sin vehículo)
  final Map<String, String> vehiculos;

  /// Personas a las que ya se les propuso el habitual (no se vuelve a pisar lo elegido)
  final Set<String> vehiculosPropuestos;

  final PropuestaImportacion? propuesta;
  final ResultadoImportacionCuadrante? resultado;
  final String? error;

  bool get ocupado => switch (operacion) {
    OperacionImportacion.cargando || OperacionImportacion.leyendoFoto || OperacionImportacion.importando => true,
    OperacionImportacion.ninguna || OperacionImportacion.importada => false,
  };

  bool get desdeFoto => imagenes.isNotEmpty;

  /// Personas con algún turno en la propuesta (las que solo tienen ausencias no llevan vehículo)
  List<String> get personasConTurnos {
    final Set<String> ids = <String>{
      for (final TurnoPropuesto t in propuesta?.turnos ?? const <TurnoPropuesto>[]) t.personalId,
    };
    return (propuesta?.personalIds ?? const <String>[]).where(ids.contains).toList();
  }

  /// Personas elegidas en más de una fila
  Set<String> get personasRepetidas {
    final Set<String> vistas = <String>{};
    return seleccion.values.where((String id) => !vistas.add(id)).toSet();
  }

  /// Códigos desconocidos distintos que quedan sin asignar
  List<String> get codigosPendientes =>
      (propuesta?.desconocidas ?? const <CeldaPendiente>[]).map((CeldaPendiente c) => c.codigo).toSet().toList()
        ..sort();

  bool get puedeAvanzar {
    if (ocupado) {
      return false;
    }
    return switch (paso) {
      PasoImportacion.archivo => hoja != null && hoja!.filas.isNotEmpty,
      PasoImportacion.personas => seleccion.isNotEmpty && personasRepetidas.isEmpty,
      PasoImportacion.vehiculos => propuesta != null,
      PasoImportacion.vistaPrevia => propuesta != null && !propuesta!.tieneDesconocidas,
    };
  }

  ImportacionCuadranteState copyWith({
    PasoImportacion? paso,
    OperacionImportacion? operacion,
    DatosImportacionCuadrante? datos,
    String? archivoNombre,
    List<ImagenCuadrante>? imagenes,
    List<String>? hojas,
    String? hojaSeleccionada,
    HojaCuadrante? hoja,
    bool limpiarHoja = false,
    int? anio,
    int? mes,
    Map<int, ResultadoEmparejamiento>? sugerencias,
    Map<int, String>? seleccion,
    Map<String, CeldaTraducida>? asignaciones,
    Map<String, int>? turnosExistentes,
    Map<String, VehiculoHabitual>? habituales,
    Map<String, String>? vehiculos,
    Set<String>? vehiculosPropuestos,
    PropuestaImportacion? propuesta,
    bool limpiarPropuesta = false,
    ResultadoImportacionCuadrante? resultado,
    String? error,
  }) {
    return ImportacionCuadranteState(
      paso: paso ?? this.paso,
      operacion: operacion ?? this.operacion,
      datos: datos ?? this.datos,
      archivoNombre: archivoNombre ?? this.archivoNombre,
      imagenes: imagenes ?? this.imagenes,
      hojas: hojas ?? this.hojas,
      hojaSeleccionada: hojaSeleccionada ?? this.hojaSeleccionada,
      hoja: limpiarHoja ? null : (hoja ?? this.hoja),
      anio: anio ?? this.anio,
      mes: mes ?? this.mes,
      sugerencias: sugerencias ?? this.sugerencias,
      seleccion: seleccion ?? this.seleccion,
      asignaciones: asignaciones ?? this.asignaciones,
      turnosExistentes: turnosExistentes ?? this.turnosExistentes,
      habituales: habituales ?? this.habituales,
      vehiculos: vehiculos ?? this.vehiculos,
      vehiculosPropuestos: vehiculosPropuestos ?? this.vehiculosPropuestos,
      propuesta: limpiarPropuesta ? null : (propuesta ?? this.propuesta),
      resultado: resultado ?? this.resultado,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    paso,
    operacion,
    datos,
    archivoNombre,
    imagenes,
    hojas,
    hojaSeleccionada,
    hoja,
    anio,
    mes,
    sugerencias,
    seleccion,
    asignaciones,
    turnosExistentes,
    habituales,
    vehiculos,
    vehiculosPropuestos,
    propuesta,
    resultado,
    error,
  ];
}
