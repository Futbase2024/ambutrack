import 'package:equatable/equatable.dart';

/// Presentación de un medicamento en el nomenclátor de la AEMPS (CIMA)
class PresentacionCimaEntity extends Equatable {
  const PresentacionCimaEntity({
    required this.nombre,
    this.codigoNacional,
    this.principioActivo,
    this.laboratorio,
    this.receta = false,
    this.comercializado = false,
  });

  /// Nombre completo de la presentación ("ACETILCISTEINA ALTER 600 MG ..., 20 comprimidos")
  final String nombre;

  /// CN con dígito de control, 7 cifras sin punto
  final String? codigoNacional;
  final String? principioActivo;
  final String? laboratorio;

  /// Medicamento sujeto a prescripción médica
  final bool receta;
  final bool comercializado;

  @override
  List<Object?> get props => <Object?>[codigoNacional, nombre, principioActivo, laboratorio, receta, comercializado];
}
