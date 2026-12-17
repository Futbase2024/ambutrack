import 'package:equatable/equatable.dart';

/// Parámetros configurables de la empresa (`empresas.configuracion -> parametros`, RPC `fn_parametros_empresa`)
///
/// La empresa solo guarda los que cambia; el resto toma el valor por defecto.
class ParametrosEmpresaEntity extends Equatable {
  const ParametrosEmpresaEntity({
    this.oxigenoUmbralBajoPct = porDefectoOxigenoBajo,
    this.oxigenoUmbralMedioPct = porDefectoOxigenoMedio,
    this.rutaAdelantoMin = porDefectoRutaAdelanto,
    this.rutaMargenRetrasoMin = porDefectoRutaMargen,
    this.rutaParadaMin = porDefectoRutaParada,
    this.rutaParadaCamillaMin = porDefectoRutaParadaCamilla,
  });

  static const int porDefectoOxigenoBajo = 25;
  static const int porDefectoOxigenoMedio = 50;
  static const int porDefectoRutaAdelanto = 30;
  static const int porDefectoRutaMargen = 15;
  static const int porDefectoRutaParada = 5;
  static const int porDefectoRutaParadaCamilla = 10;

  /// Nivel (%) igual o inferior al que una botella se pide sola a farmacia
  final int oxigenoUmbralBajoPct;

  /// Nivel (%) hasta el que la botella se muestra en ámbar
  final int oxigenoUmbralMedioPct;

  /// Ruta compartida: la recogida se adelanta como mucho estos minutos respecto a ir directo
  final int rutaAdelantoMin;

  /// Ruta compartida: retraso máximo admitido sobre la cita (min)
  final int rutaMargenRetrasoMin;

  /// Ruta compartida: minutos en cada parada (paciente sentado / en camilla)
  final int rutaParadaMin;
  final int rutaParadaCamillaMin;

  /// Mensaje de error si los valores no son válidos (mismas reglas que la RPC), o null
  String? get error {
    if (oxigenoUmbralBajoPct < 5 || oxigenoUmbralBajoPct > 90) {
      return 'El umbral de oxígeno bajo debe estar entre 5 y 90 %.';
    }
    if (oxigenoUmbralMedioPct <= oxigenoUmbralBajoPct || oxigenoUmbralMedioPct > 95) {
      return 'El umbral de aviso debe ser mayor que el de oxígeno bajo y como mucho 95 %.';
    }
    if (rutaAdelantoMin < 0 || rutaAdelantoMin > 120) {
      return 'El adelanto máximo de recogida debe estar entre 0 y 120 min.';
    }
    if (rutaMargenRetrasoMin < 0 || rutaMargenRetrasoMin > 60) {
      return 'El margen de retraso debe estar entre 0 y 60 min.';
    }
    if (rutaParadaMin < 1 || rutaParadaMin > 30) {
      return 'El tiempo de parada debe estar entre 1 y 30 min.';
    }
    if (rutaParadaCamillaMin < 1 || rutaParadaCamillaMin > 60) {
      return 'El tiempo de parada con camilla debe estar entre 1 y 60 min.';
    }
    return null;
  }

  ParametrosEmpresaEntity copyWith({
    int? oxigenoUmbralBajoPct,
    int? oxigenoUmbralMedioPct,
    int? rutaAdelantoMin,
    int? rutaMargenRetrasoMin,
    int? rutaParadaMin,
    int? rutaParadaCamillaMin,
  }) => ParametrosEmpresaEntity(
    oxigenoUmbralBajoPct: oxigenoUmbralBajoPct ?? this.oxigenoUmbralBajoPct,
    oxigenoUmbralMedioPct: oxigenoUmbralMedioPct ?? this.oxigenoUmbralMedioPct,
    rutaAdelantoMin: rutaAdelantoMin ?? this.rutaAdelantoMin,
    rutaMargenRetrasoMin: rutaMargenRetrasoMin ?? this.rutaMargenRetrasoMin,
    rutaParadaMin: rutaParadaMin ?? this.rutaParadaMin,
    rutaParadaCamillaMin: rutaParadaCamillaMin ?? this.rutaParadaCamillaMin,
  );

  @override
  List<Object?> get props => <Object?>[
    oxigenoUmbralBajoPct,
    oxigenoUmbralMedioPct,
    rutaAdelantoMin,
    rutaMargenRetrasoMin,
    rutaParadaMin,
    rutaParadaCamillaMin,
  ];
}
