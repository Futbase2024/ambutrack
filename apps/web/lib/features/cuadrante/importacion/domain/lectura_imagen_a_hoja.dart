import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/cuadrante_excel_parser.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';

/// Convierte la lectura de la foto en la misma [HojaCuadrante] que da el Excel,
/// para que el resto del asistente (emparejar, traducir, vista previa) sea igual.
class LecturaImagenAHoja {
  const LecturaImagenAHoja();

  static const String nombreHoja = 'Foto';

  HojaCuadrante convertir(LecturaImagenCuadranteEntity lectura) {
    final int dias = _numeroDias(lectura);
    final List<FilaCuadrante> filas = <FilaCuadrante>[];
    for (int i = 0; i < lectura.filas.length; i++) {
      final FilaLeidaImagenEntity f = lectura.filas[i];
      final Map<int, String> codigos = <int, String>{
        for (int d = 1; d <= dias && d <= f.codigos.length; d++)
          if (CuadranteExcelParser.normalizarCodigo(f.codigos[d - 1]).isNotEmpty)
            d: CuadranteExcelParser.normalizarCodigo(f.codigos[d - 1]),
      };
      if (f.nombre.isEmpty || codigos.isEmpty) {
        continue;
      }
      filas.add(
        FilaCuadrante(
          // Posición en la lectura: el número de la hoja puede faltar o repetirse
          filaExcel: i + 1,
          nombre: f.nombre,
          codigos: codigos,
          diasDudosos: f.diasDudosos.where((int d) => d <= dias).toSet(),
        ),
      );
    }
    return HojaCuadrante(
      nombreHoja: nombreHoja,
      anio: lectura.anio,
      mes: lectura.mes,
      numeroDias: dias,
      filas: filas,
      avisos: lectura.avisos,
    );
  }

  /// Columnas de día: lo que diga la IA (28-31) o, si no, la fila más larga
  int _numeroDias(LecturaImagenCuadranteEntity lectura) {
    if (lectura.numeroDias >= 28 && lectura.numeroDias <= 31) {
      return lectura.numeroDias;
    }
    final int maximo = lectura.filas.fold<int>(0, (int m, FilaLeidaImagenEntity f) {
      return f.codigos.length > m ? f.codigos.length : m;
    });
    return maximo.clamp(28, 31);
  }
}
