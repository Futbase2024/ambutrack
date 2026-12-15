import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/datos_listado_personal.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/preparador_importacion_personal.dart';
import 'package:equatable/equatable.dart';

/// Operación en curso o última terminada
enum OperacionImportacionPersonal { cargando, ninguna, leyendo, importando, importada }

/// Filtro de la tabla de revisión
enum FiltroImportacionPersonal {
  todas('Todas'),
  nuevas('Nuevas'),
  existentes('Ya existen'),
  repetidas('Repetidas'),
  soloNombre('Solo nombre'),
  conAvisos('Con avisos'),
  marcadas('Marcadas');

  const FiltroImportacionPersonal(this.etiqueta);

  final String etiqueta;
}

/// Estado de la pantalla "Importar personal"
class ImportacionPersonalState extends Equatable {
  const ImportacionPersonalState({
    this.operacion = OperacionImportacionPersonal.cargando,
    this.existentes,
    this.archivoNombre,
    this.avisosLectura = const <String>[],
    this.filas = const <FilaRevision>[],
    this.seleccion = const <int>{},
    this.filtro = FiltroImportacionPersonal.todas,
    this.busqueda = '',
    this.resultado,
    this.error,
  });

  final OperacionImportacionPersonal operacion;

  /// Fichas de la empresa (null mientras cargan)
  final List<PersonalExistenteEntity>? existentes;
  final String? archivoNombre;

  /// Avisos generales de la IA (página cortada, etc.)
  final List<String> avisosLectura;
  final List<FilaRevision> filas;

  /// Índices de las filas marcadas para importar
  final Set<int> seleccion;
  final FiltroImportacionPersonal filtro;
  final String busqueda;
  final ResultadoImportacionPersonal? resultado;

  /// Error a mostrar una vez (cualquier emit posterior lo limpia)
  final String? error;

  bool get ocupado =>
      operacion == OperacionImportacionPersonal.cargando ||
      operacion == OperacionImportacionPersonal.leyendo ||
      operacion == OperacionImportacionPersonal.importando;

  bool cumple(FilaRevision f, FiltroImportacionPersonal filtro) => switch (filtro) {
        FiltroImportacionPersonal.todas => true,
        FiltroImportacionPersonal.nuevas => f.estado == EstadoFilaImportacion.nueva,
        FiltroImportacionPersonal.existentes => f.estado == EstadoFilaImportacion.existente,
        FiltroImportacionPersonal.repetidas => f.estado == EstadoFilaImportacion.repetida,
        FiltroImportacionPersonal.soloNombre => f.estado == EstadoFilaImportacion.soloNombre,
        FiltroImportacionPersonal.conAvisos => f.avisos.isNotEmpty,
        FiltroImportacionPersonal.marcadas => seleccion.contains(f.indice),
      };

  int contar(FiltroImportacionPersonal filtro) => filas.where((FilaRevision f) => cumple(f, filtro)).length;

  /// Filas que se ven con el filtro y la búsqueda actuales
  List<FilaRevision> get visibles {
    final String q = NormalizadorPersonal.texto(busqueda);
    return filas.where((FilaRevision f) {
      if (!cumple(f, filtro)) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      final String texto = NormalizadorPersonal.texto(
        '${f.fila.nombreCompleto} ${f.fila.dni} ${f.fila.poblacion} ${f.fila.codigo} '
        '${f.existente?.nombreCompleto ?? ''}',
      );
      return texto.contains(q);
    }).toList();
  }

  List<FilaRevision> get marcadas => filas.where((FilaRevision f) => seleccion.contains(f.indice)).toList();

  int get marcadasCrear => marcadas.where((FilaRevision f) => f.estado != EstadoFilaImportacion.existente).length;

  int get marcadasCompletar => marcadas.length - marcadasCrear;

  ImportacionPersonalState copyWith({
    OperacionImportacionPersonal? operacion,
    List<PersonalExistenteEntity>? existentes,
    String? archivoNombre,
    List<String>? avisosLectura,
    List<FilaRevision>? filas,
    Set<int>? seleccion,
    FiltroImportacionPersonal? filtro,
    String? busqueda,
    ResultadoImportacionPersonal? resultado,
    String? error,
  }) {
    return ImportacionPersonalState(
      operacion: operacion ?? this.operacion,
      existentes: existentes ?? this.existentes,
      archivoNombre: archivoNombre ?? this.archivoNombre,
      avisosLectura: avisosLectura ?? this.avisosLectura,
      filas: filas ?? this.filas,
      seleccion: seleccion ?? this.seleccion,
      filtro: filtro ?? this.filtro,
      busqueda: busqueda ?? this.busqueda,
      resultado: resultado ?? this.resultado,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        operacion,
        existentes,
        archivoNombre,
        avisosLectura,
        filas,
        seleccion,
        filtro,
        busqueda,
        resultado,
        error,
      ];
}
