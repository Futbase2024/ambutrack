import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/datos_listado_personal.dart';
import 'package:equatable/equatable.dart';

/// Situación de una fila del listado respecto al personal ya dado de alta
enum EstadoFilaImportacion {
  nueva('Nueva'),
  existente('Ya existe'),
  repetida('Repetida'),
  soloNombre('Solo nombre');

  const EstadoFilaImportacion(this.etiqueta);

  final String etiqueta;
}

/// Fila del listado ya comparada con las fichas de la empresa
class FilaRevision extends Equatable {
  const FilaRevision({
    required this.indice,
    required this.fila,
    required this.datos,
    required this.estado,
    this.existente,
    this.coincidePorDni = false,
    this.camposACompletar = const <String>[],
    this.avisos = const <String>[],
    this.repetidaDe,
  });

  /// Posición en el listado leído (identifica la fila aunque se edite)
  final int indice;
  final FilaListadoPersonal fila;
  final DatosLimpiosPersonal datos;
  final EstadoFilaImportacion estado;

  /// Ficha con la que coincide (por DNI o por nombre)
  final PersonalExistenteEntity? existente;
  final bool coincidePorDni;

  /// Datos que se rellenarían en la ficha existente
  final List<String> camposACompletar;

  /// Avisos de limpieza y coincidencias dudosas
  final List<String> avisos;

  /// Índice de la fila que se queda cuando esta está repetida en el listado
  final int? repetidaDe;

  /// Se puede marcar para importar
  bool get seleccionable => switch (estado) {
        EstadoFilaImportacion.nueva || EstadoFilaImportacion.soloNombre => true,
        EstadoFilaImportacion.existente => camposACompletar.isNotEmpty,
        EstadoFilaImportacion.repetida => false,
      };

  /// Lo que se manda a la RPC si la fila está marcada
  PersonaImportarEntity aPersona() {
    final bool completar = estado == EstadoFilaImportacion.existente;
    return PersonaImportarEntity(
      accion: completar ? AccionImportacionPersonal.completar : AccionImportacionPersonal.crear,
      personalId: completar ? existente?.id : null,
      nombre: fila.nombre.trim().toUpperCase(),
      apellidos: fila.apellidos.trim().toUpperCase(),
      dni: datos.dni,
      nass: datos.nass,
      direccion: datos.direccion,
      codigoPostal: datos.codigoPostal,
      poblacion: datos.poblacion,
      telefono: datos.telefono,
      movil: datos.movil,
      email: datos.email,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[indice, fila, datos, estado, existente, coincidePorDni, camposACompletar, avisos, repetidaDe];
}

/// Compara el listado con las fichas existentes y decide el estado de cada fila
class PreparadorImportacionPersonal {
  const PreparadorImportacionPersonal();

  List<FilaRevision> preparar(List<FilaListadoPersonal> filas, List<PersonalExistenteEntity> existentes) {
    final Map<String, PersonalExistenteEntity> porDni = <String, PersonalExistenteEntity>{
      for (final PersonalExistenteEntity e in existentes)
        if (e.dni != null) NormalizadorPersonal.dni(e.dni!): e,
    };
    final Map<String, PersonalExistenteEntity> porNombre = <String, PersonalExistenteEntity>{
      for (final PersonalExistenteEntity e in existentes) NormalizadorPersonal.claveNombre(e.nombre, e.apellidos): e,
    };
    final List<FilaRevision> base = <FilaRevision>[
      for (int i = 0; i < filas.length; i++) _comparar(i, filas[i], porDni, porNombre),
    ];
    return _marcarRepetidas(base);
  }

  /// Filas marcadas al abrir la revisión: las nuevas con algún dato
  static Set<int> seleccionPorDefecto(List<FilaRevision> filas) => <int>{
        for (final FilaRevision f in filas)
          if (f.estado == EstadoFilaImportacion.nueva) f.indice,
      };

  FilaRevision _comparar(
    int indice,
    FilaListadoPersonal fila,
    Map<String, PersonalExistenteEntity> porDni,
    Map<String, PersonalExistenteEntity> porNombre,
  ) {
    final DatosLimpiosPersonal datos = DatosLimpiosPersonal.de(fila);
    final List<String> avisos = <String>[
      if (fila.dudosa) 'Lectura dudosa: compara con el documento',
      if (fila.nombre.trim().isEmpty || fila.apellidos.trim().isEmpty) 'Falta el nombre o los apellidos',
      ...datos.avisos,
    ];
    final PersonalExistenteEntity? mismoDni = datos.dni == null ? null : porDni[datos.dni];
    if (mismoDni != null) {
      return FilaRevision(
        indice: indice,
        fila: fila,
        datos: datos,
        estado: EstadoFilaImportacion.existente,
        existente: mismoDni,
        coincidePorDni: true,
        camposACompletar: datos.camposACompletar(mismoDni),
        avisos: avisos,
      );
    }
    final String clave = NormalizadorPersonal.claveNombre(fila.nombre, fila.apellidos);
    final PersonalExistenteEntity? mismoNombre = porNombre[clave];
    if (mismoNombre != null) {
      final String? otroDni = mismoNombre.dni == null ? null : NormalizadorPersonal.dni(mismoNombre.dni!);
      if (otroDni == null || datos.dni == null) {
        return FilaRevision(
          indice: indice,
          fila: fila,
          datos: datos,
          estado: EstadoFilaImportacion.existente,
          existente: mismoNombre,
          camposACompletar: datos.camposACompletar(mismoNombre),
          avisos: avisos,
        );
      }
      avisos.add('Hay una ficha con el mismo nombre y otro DNI ($otroDni)');
    }
    return FilaRevision(
      indice: indice,
      fila: fila,
      datos: datos,
      estado: datos.vacio ? EstadoFilaImportacion.soloNombre : EstadoFilaImportacion.nueva,
      avisos: avisos,
    );
  }

  /// Si una persona sale varias veces se queda la fila con más datos; el resto, "Repetida"
  List<FilaRevision> _marcarRepetidas(List<FilaRevision> filas) {
    final Map<String, List<FilaRevision>> grupos = <String, List<FilaRevision>>{};
    for (final FilaRevision f in filas) {
      final String clave = f.datos.dni ?? 'N:${NormalizadorPersonal.claveNombre(f.fila.nombre, f.fila.apellidos)}';
      (grupos[clave] ??= <FilaRevision>[]).add(f);
    }
    final Map<int, int> repetidaDe = <int, int>{};
    for (final List<FilaRevision> grupo in grupos.values.where((List<FilaRevision> g) => g.length > 1)) {
      final FilaRevision principal =
          grupo.reduce((FilaRevision a, FilaRevision b) => b.datos.rellenos > a.datos.rellenos ? b : a);
      for (final FilaRevision f in grupo) {
        if (f.indice != principal.indice) {
          repetidaDe[f.indice] = principal.indice;
        }
      }
    }
    return <FilaRevision>[
      for (final FilaRevision f in filas)
        if (repetidaDe[f.indice] case final int de)
          FilaRevision(
            indice: f.indice,
            fila: f.fila,
            datos: f.datos,
            estado: EstadoFilaImportacion.repetida,
            existente: f.existente,
            coincidePorDni: f.coincidePorDni,
            avisos: <String>['Repetida: se importa la otra fila de ${f.fila.nombreCompleto}', ...f.avisos],
            repetidaDe: de,
          )
        else
          f,
    ];
  }
}
