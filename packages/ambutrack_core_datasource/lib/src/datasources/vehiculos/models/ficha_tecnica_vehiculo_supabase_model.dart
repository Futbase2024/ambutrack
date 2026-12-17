import '../entities/ficha_tecnica_vehiculo.dart';

/// Mapeo de [FichaTecnicaVehiculo] con las columnas de `tvehiculos`
class FichaTecnicaVehiculoSupabaseModel {
  const FichaTecnicaVehiculoSupabaseModel._();

  /// Columnas que hay que pedir en los SELECT de vehículos
  static const List<String> columnas = <String>[
    'version',
    'color',
    'potencia_cv',
    'cilindrada',
    'tipo_combustible',
    'nivel_emisiones',
    'medida_neumaticos',
    'mma_kg',
    'longitud_mm',
    'anchura_mm',
    'altura_mm',
    'contrasena_homologacion',
    'tarjeta_itv',
    'fecha_primera_matriculacion',
    'ultima_itv',
    'ficha_tecnica_url',
  ];

  /// Lee la ficha de una fila de `tvehiculos`. Devuelve null si la fila no
  /// trae ninguna de sus columnas (SELECT parcial).
  static FichaTecnicaVehiculo? fromJson(Map<String, dynamic> json) {
    if (!columnas.any(json.containsKey)) {
      return null;
    }
    return FichaTecnicaVehiculo(
      version: json['version'] as String?,
      color: json['color'] as String?,
      potenciaCv: _entero(json['potencia_cv']),
      cilindrada: _entero(json['cilindrada']),
      tipoCombustible: json['tipo_combustible'] as String?,
      nivelEmisiones: json['nivel_emisiones'] as String?,
      medidaNeumaticos: json['medida_neumaticos'] as String?,
      mmaKg: _entero(json['mma_kg']),
      longitudMm: _entero(json['longitud_mm']),
      anchuraMm: _entero(json['anchura_mm']),
      alturaMm: _entero(json['altura_mm']),
      contrasenaHomologacion: json['contrasena_homologacion'] as String?,
      tarjetaItv: json['tarjeta_itv'] as String?,
      fechaPrimeraMatriculacion: _fecha(json['fecha_primera_matriculacion']),
      ultimaItv: _fecha(json['ultima_itv']),
      fichaTecnicaUrl: json['ficha_tecnica_url'] as String?,
    );
  }

  /// Columnas a escribir en `tvehiculos`
  static Map<String, dynamic> toJson(FichaTecnicaVehiculo f) {
    return <String, dynamic>{
      'version': f.version,
      'color': f.color,
      'potencia_cv': f.potenciaCv,
      'cilindrada': f.cilindrada,
      'tipo_combustible': f.tipoCombustible,
      'nivel_emisiones': f.nivelEmisiones,
      'medida_neumaticos': f.medidaNeumaticos,
      'mma_kg': f.mmaKg,
      'longitud_mm': f.longitudMm,
      'anchura_mm': f.anchuraMm,
      'altura_mm': f.alturaMm,
      'contrasena_homologacion': f.contrasenaHomologacion,
      'tarjeta_itv': f.tarjetaItv,
      'fecha_primera_matriculacion': _soloFecha(f.fechaPrimeraMatriculacion),
      'ultima_itv': _soloFecha(f.ultimaItv),
      'ficha_tecnica_url': f.fichaTecnicaUrl,
    };
  }

  static int? _entero(Object? v) => v is num ? v.toInt() : null;

  static DateTime? _fecha(Object? v) => v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;

  static String? _soloFecha(DateTime? d) => d?.toIso8601String().substring(0, 10);
}
