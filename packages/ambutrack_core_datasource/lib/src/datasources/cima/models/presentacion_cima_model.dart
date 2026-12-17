import '../entities/presentacion_cima_entity.dart';

/// Fila de la respuesta de la función `cima-medicamento`
class PresentacionCimaModel {
  const PresentacionCimaModel(this.json);

  final Map<String, dynamic> json;

  static String? _texto(Object? v) {
    final String s = v?.toString().trim() ?? '';
    return s.isEmpty ? null : s;
  }

  PresentacionCimaEntity toEntity() => PresentacionCimaEntity(
    nombre: _texto(json['nombre']) ?? 'Sin nombre',
    codigoNacional: _texto(json['cn']),
    principioActivo: _texto(json['principio_activo']),
    laboratorio: _texto(json['laboratorio']),
    receta: json['receta'] == true,
    comercializado: json['comercializado'] == true,
  );
}
