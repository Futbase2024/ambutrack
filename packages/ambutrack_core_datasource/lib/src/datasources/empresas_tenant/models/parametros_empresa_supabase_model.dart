import '../entities/parametros_empresa_entity.dart';

int _entero(Object? v, int porDefecto) =>
    v is num ? v.toInt() : (num.tryParse(v?.toString() ?? '')?.toInt() ?? porDefecto);

/// JSON de `fn_parametros_empresa` / `fn_guardar_parametros_empresa`
class ParametrosEmpresaSupabaseModel {
  const ParametrosEmpresaSupabaseModel(this.json);

  factory ParametrosEmpresaSupabaseModel.fromEntity(ParametrosEmpresaEntity e) =>
      ParametrosEmpresaSupabaseModel(<String, dynamic>{
        'oxigeno_umbral_bajo_pct': e.oxigenoUmbralBajoPct,
        'oxigeno_umbral_medio_pct': e.oxigenoUmbralMedioPct,
      });

  final Map<String, dynamic> json;

  ParametrosEmpresaEntity toEntity() => ParametrosEmpresaEntity(
    oxigenoUmbralBajoPct: _entero(json['oxigeno_umbral_bajo_pct'], ParametrosEmpresaEntity.porDefectoOxigenoBajo),
    oxigenoUmbralMedioPct: _entero(json['oxigeno_umbral_medio_pct'], ParametrosEmpresaEntity.porDefectoOxigenoMedio),
  );
}
