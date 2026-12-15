import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Normalización de los datos de una fila del listado antes de grabarla
class NormalizadorPersonal {
  const NormalizadorPersonal._();

  static const String _letrasDni = 'TRWAGMYFPDXBNJZSQVHLCKE';
  static final RegExp _noAlfanumerico = RegExp('[^0-9A-Z]');
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$');

  /// "20.071.665.W" → "20071665W"
  static String dni(String valor) => valor.toUpperCase().replaceAll(_noAlfanumerico, '');

  /// DNI o NIE con letra de control correcta (recibe el valor ya normalizado)
  static bool dniValido(String normalizado) {
    final RegExpMatch? dni = RegExp(r'^(\d{8})([A-Z])$').firstMatch(normalizado);
    if (dni != null) {
      return _letrasDni[int.parse(dni.group(1)!) % 23] == dni.group(2);
    }
    final RegExpMatch? nie = RegExp(r'^([XYZ])(\d{7})([A-Z])$').firstMatch(normalizado);
    if (nie != null) {
      final int numero = int.parse('${'XYZ'.indexOf(nie.group(1)!)}${nie.group(2)}');
      return _letrasDni[numero % 23] == nie.group(3);
    }
    return false;
  }

  /// Texto en mayúsculas, sin tildes ni signos, para comparar nombres
  static String texto(String valor) {
    const String con = 'ÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛ';
    const String sin = 'AAAAEEEEIIIIOOOOUUUU';
    final StringBuffer sb = StringBuffer();
    for (final String c in valor.toUpperCase().split('')) {
      final int i = con.indexOf(c);
      sb.write(i < 0 ? c : sin[i]);
    }
    return sb.toString().replaceAll(RegExp('[^A-Z0-9Ñ]+'), ' ').trim();
  }

  /// Clave de un nombre que no depende del orden: "ORTEGA PEREZ AIDA" = "AIDA ORTEGA PEREZ"
  static String claveNombre(String nombre, String apellidos) {
    final List<String> palabras = texto('$nombre $apellidos').split(' ').where((String p) => p.isNotEmpty).toList()
      ..sort();
    return palabras.join(' ');
  }

  static bool emailValido(String valor) => _email.hasMatch(valor.trim());

  /// Solo los dígitos de un teléfono, o null si no tiene al menos 9
  static String? telefono(String valor) {
    final String digitos = valor.replaceAll(RegExp(r'\D'), '');
    return digitos.length >= 9 ? digitos : null;
  }
}

/// Datos de una fila ya limpios, tal como se mandarían a la base de datos
class DatosLimpiosPersonal extends Equatable {
  const DatosLimpiosPersonal({
    this.dni,
    this.nass,
    this.direccion,
    this.codigoPostal,
    this.poblacion,
    this.telefono,
    this.movil,
    this.email,
    this.avisos = const <String>[],
  });

  /// Reparte teléfonos (móvil = empieza por 6 o 7) y descarta lo que no sirve, con aviso
  factory DatosLimpiosPersonal.de(FilaListadoPersonal f) {
    final List<String> avisos = <String>[];
    final String dni = NormalizadorPersonal.dni(f.dni);
    if (dni.isNotEmpty && !NormalizadorPersonal.dniValido(dni)) {
      avisos.add('DNI "${f.dni}" no válido: revísalo');
    }
    final List<String> telefonos = <String>[];
    for (final String t in <String>[f.telefono1, f.telefono2]) {
      final String? limpio = NormalizadorPersonal.telefono(t);
      if (limpio != null && !telefonos.contains(limpio)) {
        telefonos.add(limpio);
      } else if (limpio == null && t.trim().isNotEmpty) {
        avisos.add('Teléfono "$t" incompleto: no se importará');
      }
    }
    String? movil;
    String? fijo;
    for (final String t in telefonos) {
      final bool esMovil = t.startsWith('6') || t.startsWith('7');
      if (esMovil && movil == null) {
        movil = t;
      } else if (fijo == null) {
        fijo = t;
      } else {
        movil ??= t;
      }
    }
    final String email = f.email.trim();
    final bool emailOk = NormalizadorPersonal.emailValido(email);
    if (email.isNotEmpty && !emailOk) {
      avisos.add('E-mail "$email" incompleto: no se importará');
    }
    return DatosLimpiosPersonal(
      dni: dni.isEmpty ? null : dni,
      nass: _o(f.nass),
      direccion: _o(f.direccion),
      codigoPostal: _o(f.codigoPostal),
      poblacion: _o(f.poblacion),
      telefono: fijo,
      movil: movil,
      email: emailOk ? email.toLowerCase() : null,
      avisos: avisos,
    );
  }

  final String? dni;
  final String? nass;
  final String? direccion;
  final String? codigoPostal;
  final String? poblacion;
  final String? telefono;
  final String? movil;
  final String? email;

  /// Problemas detectados al limpiar
  final List<String> avisos;

  static String? _o(String v) => v.trim().isEmpty ? null : v.trim();

  /// Número de datos rellenos (para elegir la mejor fila entre repetidas)
  int get rellenos => <String?>[dni, nass, direccion, codigoPostal, poblacion, telefono, movil, email]
      .where((String? v) => v != null)
      .length;

  /// Sin ningún dato aparte del nombre
  bool get vacio => rellenos == 0;

  /// Campos que rellenaría en una ficha existente (solo los que allí están vacíos)
  List<String> camposACompletar(PersonalExistenteEntity e) => <String>[
        if (e.dni == null && dni != null) 'DNI',
        if (e.nass == null && nass != null) 'NASS',
        if (e.direccion == null && direccion != null) 'Dirección',
        if (e.codigoPostal == null && codigoPostal != null) 'C.P.',
        if (!e.tienePoblacion && (poblacion != null || codigoPostal != null)) 'Población',
        if (e.telefono == null && telefono != null) 'Teléfono',
        if (e.movil == null && movil != null) 'Móvil',
        if (e.email == null && email != null) 'E-mail',
      ];

  @override
  List<Object?> get props => <Object?>[dni, nass, direccion, codigoPostal, poblacion, telefono, movil, email, avisos];
}
