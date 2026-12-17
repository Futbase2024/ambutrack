import 'package:equatable/equatable.dart';

/// Datos técnicos del vehículo tal como vienen en la tarjeta ITV (ficha técnica).
///
/// Se guardan en columnas de `tvehiculos`; aquí se agrupan para no inflar
/// [VehiculoEntity].
class FichaTecnicaVehiculo extends Equatable {
  const FichaTecnicaVehiculo({
    this.version,
    this.color,
    this.potenciaCv,
    this.cilindrada,
    this.tipoCombustible,
    this.nivelEmisiones,
    this.medidaNeumaticos,
    this.mmaKg,
    this.longitudMm,
    this.anchuraMm,
    this.alturaMm,
    this.contrasenaHomologacion,
    this.tarjetaItv,
    this.fechaPrimeraMatriculacion,
    this.ultimaItv,
    this.fichaTecnicaUrl,
  });

  /// Factor de conversión kW → CV
  static const double cvPorKw = 1.35962;

  /// D.2 Tipo / variante / versión
  final String? version;

  /// R. Color
  final String? color;

  /// P.2 Potencia (guardada en CV; la tarjeta la da en kW)
  final int? potenciaCv;

  /// P.1 Cilindrada en cm³
  final int? cilindrada;

  /// P.3 Combustible
  final String? tipoCombustible;

  /// V.9 Nivel de emisiones (p. ej. EURO 6EA)
  final String? nivelEmisiones;

  /// L.2 Medida de los neumáticos
  final String? medidaNeumaticos;

  /// F.2 Masa máxima autorizada en kg
  final int? mmaKg;

  /// F.6 / F.5 / F.4 Dimensiones en mm
  final int? longitudMm;
  final int? anchuraMm;
  final int? alturaMm;

  /// K.1 Contraseña de homologación
  final String? contrasenaHomologacion;

  /// Nº de serie de la tarjeta ITV
  final String? tarjetaItv;

  /// Fecha de primera matriculación (base de la periodicidad de la ITV)
  final DateTime? fechaPrimeraMatriculacion;

  /// Fecha de la última ITV pasada
  final DateTime? ultimaItv;

  /// Documento de la tarjeta ITV en Storage
  final String? fichaTecnicaUrl;

  /// Potencia en kW calculada desde los CV guardados
  int? get potenciaKw => potenciaCv == null ? null : (potenciaCv! / cvPorKw).round();

  /// Si no hay ningún dato técnico
  bool get vacia => props.every((Object? p) => p == null);

  FichaTecnicaVehiculo copyWith({
    String? version,
    String? color,
    int? potenciaCv,
    int? cilindrada,
    String? tipoCombustible,
    String? nivelEmisiones,
    String? medidaNeumaticos,
    int? mmaKg,
    int? longitudMm,
    int? anchuraMm,
    int? alturaMm,
    String? contrasenaHomologacion,
    String? tarjetaItv,
    DateTime? fechaPrimeraMatriculacion,
    DateTime? ultimaItv,
    String? fichaTecnicaUrl,
  }) {
    return FichaTecnicaVehiculo(
      version: version ?? this.version,
      color: color ?? this.color,
      potenciaCv: potenciaCv ?? this.potenciaCv,
      cilindrada: cilindrada ?? this.cilindrada,
      tipoCombustible: tipoCombustible ?? this.tipoCombustible,
      nivelEmisiones: nivelEmisiones ?? this.nivelEmisiones,
      medidaNeumaticos: medidaNeumaticos ?? this.medidaNeumaticos,
      mmaKg: mmaKg ?? this.mmaKg,
      longitudMm: longitudMm ?? this.longitudMm,
      anchuraMm: anchuraMm ?? this.anchuraMm,
      alturaMm: alturaMm ?? this.alturaMm,
      contrasenaHomologacion: contrasenaHomologacion ?? this.contrasenaHomologacion,
      tarjetaItv: tarjetaItv ?? this.tarjetaItv,
      fechaPrimeraMatriculacion: fechaPrimeraMatriculacion ?? this.fechaPrimeraMatriculacion,
      ultimaItv: ultimaItv ?? this.ultimaItv,
      fichaTecnicaUrl: fichaTecnicaUrl ?? this.fichaTecnicaUrl,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        version,
        color,
        potenciaCv,
        cilindrada,
        tipoCombustible,
        nivelEmisiones,
        medidaNeumaticos,
        mmaKg,
        longitudMm,
        anchuraMm,
        alturaMm,
        contrasenaHomologacion,
        tarjetaItv,
        fechaPrimeraMatriculacion,
        ultimaItv,
        fichaTecnicaUrl,
      ];
}

/// Periodicidad de la ITV de una ambulancia (RD 920/2017, anexo I: vehículos
/// de transporte sanitario): anual hasta los 5 años desde la primera
/// matriculación y semestral a partir de ahí.
class PeriodicidadItv {
  const PeriodicidadItv._();

  /// Años desde la matriculación en los que la ITV es anual
  static const int aniosAnual = 5;

  /// Meses entre inspecciones según la antigüedad del vehículo en [fecha]
  static int mesesEntreInspecciones({required DateTime matriculacion, required DateTime fecha}) {
    final DateTime cincoAnios = DateTime(matriculacion.year + aniosAnual, matriculacion.month, matriculacion.day);
    return fecha.isBefore(cincoAnios) ? 12 : 6;
  }

  /// Próxima ITV: un año desde la matriculación si aún no ha pasado ninguna;
  /// si no, la última más el intervalo que toca por antigüedad.
  static DateTime proxima({required DateTime matriculacion, DateTime? ultimaItv}) {
    if (ultimaItv == null) {
      return DateTime(matriculacion.year + 1, matriculacion.month, matriculacion.day);
    }
    final int meses = mesesEntreInspecciones(matriculacion: matriculacion, fecha: ultimaItv);
    return DateTime(ultimaItv.year, ultimaItv.month + meses, ultimaItv.day);
  }
}
