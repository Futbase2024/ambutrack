import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Escala tipográfica única de AmbuTrack Mobile
///
/// Usar SIEMPRE estos estilos en lugar de `TextStyle(fontSize: ...)` sueltos.
/// Para variar color o peso: `AppTextStyles.body.copyWith(color: ...)`.
///
/// | Estilo        | Tamaño | Uso                                     |
/// |---------------|--------|-----------------------------------------|
/// | display       | 28     | Cifras grandes, hora destacada          |
/// | headline      | 22     | Título de página / cabecera             |
/// | title         | 20     | Título de diálogo                       |
/// | titleSmall    | 18     | Título de tarjeta / sección destacada   |
/// | subtitle      | 16     | Nombre del paciente, texto importante   |
/// | body          | 15     | Texto general                           |
/// | bodySmall     | 14     | Texto secundario                        |
/// | caption       | 12     | Metadatos, fechas                       |
/// | overline      | 11     | Etiquetas de sección en mayúsculas      |
/// | button        | 16     | Texto de botones                        |
class AppTextStyles {
  const AppTextStyles._();

  static const TextStyle display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.gray900,
    height: 1.1,
  );

  static const TextStyle headline = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.gray900,
  );

  static const TextStyle title = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.gray900,
  );

  static const TextStyle titleSmall = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.gray900,
  );

  static const TextStyle subtitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.gray900,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.gray900,
    height: 1.4,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.gray600,
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.gray600,
  );

  static const TextStyle overline = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: AppColors.gray600,
    letterSpacing: 0.5,
  );

  static const TextStyle button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );
}
