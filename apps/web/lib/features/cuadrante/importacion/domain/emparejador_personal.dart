import 'package:equatable/equatable.dart';

/// Persona de la plantilla candidata a emparejarse con un nombre de la hoja
class PersonaCandidata extends Equatable {
  const PersonaCandidata({required this.id, required this.nombreCompleto});

  final String id;

  /// Nombre y apellidos
  final String nombreCompleto;

  @override
  List<Object?> get props => <Object?>[id, nombreCompleto];
}

/// Cómo se ha encontrado la persona
enum MetodoEmparejamiento { alias, exacto, aproximado, ambiguo, ninguno }

class ResultadoEmparejamiento extends Equatable {
  const ResultadoEmparejamiento({required this.metodo, this.personalId, this.candidatos = const <PersonaCandidata>[]});

  final MetodoEmparejamiento metodo;

  /// Persona elegida (null si ambiguo o ninguno)
  final String? personalId;

  /// Opciones cuando hay varias que encajan
  final List<PersonaCandidata> candidatos;

  bool get encontrado => personalId != null;

  @override
  List<Object?> get props => <Object?>[metodo, personalId, candidatos];
}

/// Empareja los nombres de la hoja con las fichas de personal.
///
/// Orden: alias guardado → nombre exacto → aproximado. En el aproximado cada palabra
/// de la hoja debe encajar, en orden, con una palabra de la ficha: igual, inicial
/// ("J." = JOSE) o abreviatura con la misma primera letra ("FDEZ" = FERNANDEZ).
class EmparejadorPersonal {
  EmparejadorPersonal({required List<PersonaCandidata> personal, Map<String, String> alias = const <String, String>{}})
    : _personal = personal,
      _alias = alias.map((String k, String v) => MapEntry<String, String>(normalizar(k), v)),
      _porNombre = <String, List<PersonaCandidata>>{} {
    for (final PersonaCandidata p in personal) {
      _porNombre.putIfAbsent(normalizar(p.nombreCompleto), () => <PersonaCandidata>[]).add(p);
    }
  }

  final List<PersonaCandidata> _personal;
  final Map<String, String> _alias;
  final Map<String, List<PersonaCandidata>> _porNombre;

  ResultadoEmparejamiento emparejar(String nombreHoja) {
    final String clave = normalizar(nombreHoja);
    final String? porAlias = _alias[clave];
    if (porAlias != null && _personal.any((PersonaCandidata p) => p.id == porAlias)) {
      return ResultadoEmparejamiento(metodo: MetodoEmparejamiento.alias, personalId: porAlias);
    }
    final List<PersonaCandidata> exactos = _porNombre[clave] ?? const <PersonaCandidata>[];
    if (exactos.length == 1) {
      return ResultadoEmparejamiento(metodo: MetodoEmparejamiento.exacto, personalId: exactos.first.id);
    }
    if (exactos.length > 1) {
      return ResultadoEmparejamiento(metodo: MetodoEmparejamiento.ambiguo, candidatos: exactos);
    }
    return _aproximado(clave);
  }

  ResultadoEmparejamiento _aproximado(String clave) {
    final List<String> palabras = clave.split(' ');
    int mejor = -1;
    final List<PersonaCandidata> empatados = <PersonaCandidata>[];
    for (final PersonaCandidata p in _personal) {
      final int puntos = _puntuar(palabras, normalizar(p.nombreCompleto).split(' '));
      if (puntos < 0 || puntos < mejor) {
        continue;
      }
      if (puntos > mejor) {
        mejor = puntos;
        empatados.clear();
      }
      empatados.add(p);
    }
    if (empatados.length == 1) {
      return ResultadoEmparejamiento(metodo: MetodoEmparejamiento.aproximado, personalId: empatados.first.id);
    }
    if (empatados.length > 1) {
      return ResultadoEmparejamiento(metodo: MetodoEmparejamiento.ambiguo, candidatos: empatados);
    }
    return const ResultadoEmparejamiento(metodo: MetodoEmparejamiento.ninguno);
  }

  /// -1 si no encaja; si encaja, número de palabras idénticas (más = mejor)
  static int _puntuar(List<String> hoja, List<String> ficha) {
    int j = 0;
    int identicas = 0;
    for (final String palabra in hoja) {
      while (j < ficha.length && !_encaja(palabra, ficha[j])) {
        j++;
      }
      if (j == ficha.length) {
        return -1;
      }
      if (palabra == ficha[j]) {
        identicas++;
      }
      j++;
    }
    return identicas;
  }

  /// Igual, o misma primera letra y sus letras aparecen en orden en la palabra de la ficha
  static bool _encaja(String corta, String larga) {
    if (corta == larga) {
      return true;
    }
    if (corta.isEmpty || larga.isEmpty || corta[0] != larga[0] || corta.length > larga.length) {
      return false;
    }
    int i = 1;
    for (int k = 1; k < larga.length && i < corta.length; k++) {
      if (larga[k] == corta[i]) {
        i++;
      }
    }
    return i == corta.length;
  }

  static const Map<String, String> _sinTildes = <String, String>{
    'Á': 'A', 'É': 'E', 'Í': 'I', 'Ó': 'O', 'Ú': 'U', 'Ü': 'U', 'Ñ': 'N', 'Ç': 'C', //
  };

  /// Mayúsculas, sin tildes, puntos y guiones como espacio, espacios simples
  static String normalizar(String texto) {
    final String mayus = texto.toUpperCase();
    final StringBuffer sb = StringBuffer();
    for (final String ch in mayus.split('')) {
      sb.write(_sinTildes[ch] ?? (RegExp('[A-Z0-9]').hasMatch(ch) ? ch : ' '));
    }
    return sb.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}
