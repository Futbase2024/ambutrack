import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/utils/storage_documento.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Sección de la pestaña General con los datos de la tarjeta ITV
class FichaDatosTecnicos extends StatelessWidget {
  const FichaDatosTecnicos({required this.ficha, required this.columnas, super.key});

  final FichaTecnicaVehiculo? ficha;

  /// Cómo repartir los datos en dos columnas lo decide la pestaña
  final Widget Function(List<Widget> izquierda, List<Widget> derecha) columnas;

  static final NumberFormat _miles = NumberFormat('#,##0', 'es_ES');

  static String? _num(int? v, String unidad) => v == null ? null : '${_miles.format(v)} $unidad';

  /// Medidas "largo × ancho × alto" en mm
  static String? _medidas(FichaTecnicaVehiculo f) {
    if (f.longitudMm == null && f.anchuraMm == null && f.alturaMm == null) {
      return null;
    }
    String m(int? v) => v == null ? '?' : _miles.format(v);
    return '${m(f.longitudMm)} × ${m(f.anchuraMm)} × ${m(f.alturaMm)} mm';
  }

  @override
  Widget build(BuildContext context) {
    final FichaTecnicaVehiculo f = ficha ?? const FichaTecnicaVehiculo();
    final String? url = f.fichaTecnicaUrl;
    final String? etiqueta = EtiquetaDgt.estimar(combustible: f.tipoCombustible, emisiones: f.nivelEmisiones);
    return FichaSeccion(
      title: 'Datos técnicos (tarjeta ITV)',
      subtitle: f.vacia ? 'Sin datos: edita el vehículo y usa "Leer ficha técnica"' : null,
      trailing: url == null
          ? null
          : TextButton.icon(
              onPressed: () => unawaited(StorageDocumento.abrir(url)),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18, color: AppColors.info),
              label: const Text('Ver ficha técnica'),
            ),
      children: <Widget>[
        columnas(
          <Widget>[
            FichaDato(label: 'Versión', value: f.version),
            FichaDato(label: 'Color', value: f.color),
            FichaDato(
              label: 'Potencia',
              value: f.potenciaCv == null ? null : '${f.potenciaKw} kW (${f.potenciaCv} CV)',
            ),
            FichaDato(label: 'Cilindrada', value: _num(f.cilindrada, 'cm³')),
            FichaDato(label: 'Combustible', value: f.tipoCombustible),
            FichaDato(label: 'Emisiones', value: f.nivelEmisiones),
            FichaDato(label: 'Etiqueta DGT (estimada)', value: etiqueta),
          ],
          <Widget>[
            FichaDato(label: 'MMA', value: _num(f.mmaKg, 'kg')),
            FichaDato(label: 'Medidas (L × A × H)', value: _medidas(f)),
            FichaDato(label: 'Neumáticos', value: f.medidaNeumaticos, mono: true),
            FichaDato(label: 'Contraseña homologación', value: f.contrasenaHomologacion, mono: true),
            FichaDato(label: 'Nº tarjeta ITV', value: f.tarjetaItv, mono: true),
            FichaDato(
              label: '1ª matriculación',
              value: f.fechaPrimeraMatriculacion == null ? null : fichaFecha(f.fechaPrimeraMatriculacion),
            ),
            FichaDato(label: 'Última ITV', value: f.ultimaItv == null ? null : fichaFecha(f.ultimaItv)),
          ],
        ),
      ],
    );
  }
}

/// Distintivo ambiental de la DGT deducido del combustible y la norma Euro.
///
/// Solo distingue B y C (diésel/gasolina); híbridos y eléctricos (ECO/0) no
/// se pueden deducir de estos datos y devuelven null.
class EtiquetaDgt {
  const EtiquetaDgt._();

  static String? estimar({required String? combustible, required String? emisiones}) {
    final int? euro = int.tryParse(RegExp(r'EURO\s*(\d)', caseSensitive: false).firstMatch(emisiones ?? '')?.group(1) ?? '');
    final String c = (combustible ?? '').toUpperCase();
    if (euro == null || c.isEmpty) {
      return null;
    }
    final bool diesel = RegExp(r'(^|[^A-Z])D([^A-Z]|$)|GAS[OÓ]LEO|DI[EÉ]SEL').hasMatch(c);
    final bool gasolina = RegExp(r'(^|[^A-Z])G([^A-Z]|$)|GASOLINA').hasMatch(c);
    if (diesel) {
      return euro >= 6 ? 'C (verde)' : (euro >= 4 ? 'B (amarilla)' : 'Sin distintivo');
    }
    if (gasolina) {
      return euro >= 4 ? 'C (verde)' : (euro == 3 ? 'B (amarilla)' : 'Sin distintivo');
    }
    return null;
  }
}
