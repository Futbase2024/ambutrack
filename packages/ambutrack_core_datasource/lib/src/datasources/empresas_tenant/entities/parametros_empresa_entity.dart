import 'package:equatable/equatable.dart';

/// Parámetros configurables de la empresa (`empresas.configuracion -> parametros`, RPC `fn_parametros_empresa`)
///
/// La empresa solo guarda los que cambia; el resto toma el valor por defecto.
class ParametrosEmpresaEntity extends Equatable {
  const ParametrosEmpresaEntity({
    this.oxigenoUmbralBajoPct = porDefectoOxigenoBajo,
    this.oxigenoUmbralMedioPct = porDefectoOxigenoMedio,
  });

  static const int porDefectoOxigenoBajo = 25;
  static const int porDefectoOxigenoMedio = 50;

  /// Nivel (%) igual o inferior al que una botella se pide sola a farmacia
  final int oxigenoUmbralBajoPct;

  /// Nivel (%) hasta el que la botella se muestra en ámbar
  final int oxigenoUmbralMedioPct;

  /// Mensaje de error si los valores no son válidos (mismas reglas que la RPC), o null
  String? get error {
    if (oxigenoUmbralBajoPct < 5 || oxigenoUmbralBajoPct > 90) {
      return 'El umbral de oxígeno bajo debe estar entre 5 y 90 %.';
    }
    if (oxigenoUmbralMedioPct <= oxigenoUmbralBajoPct || oxigenoUmbralMedioPct > 95) {
      return 'El umbral de aviso debe ser mayor que el de oxígeno bajo y como mucho 95 %.';
    }
    return null;
  }

  ParametrosEmpresaEntity copyWith({int? oxigenoUmbralBajoPct, int? oxigenoUmbralMedioPct}) => ParametrosEmpresaEntity(
    oxigenoUmbralBajoPct: oxigenoUmbralBajoPct ?? this.oxigenoUmbralBajoPct,
    oxigenoUmbralMedioPct: oxigenoUmbralMedioPct ?? this.oxigenoUmbralMedioPct,
  );

  @override
  List<Object?> get props => <Object?>[oxigenoUmbralBajoPct, oxigenoUmbralMedioPct];
}
