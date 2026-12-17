import '../entities/lectura_ficha_tecnica_entity.dart';

/// Respuesta de la edge function `leer-ficha-tecnica`
class LecturaFichaTecnicaModel {
  const LecturaFichaTecnicaModel(this.json);

  final Map<String, dynamic> json;

  LecturaFichaTecnicaEntity toEntity() {
    final Map<String, dynamic> c = (json['campos'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    String? t(String k) => _texto(c[k]);
    int? n(String k) => _entero(c[k]);
    return LecturaFichaTecnicaEntity(
      matricula: t('matricula'),
      matriculaDeEtiqueta: c['matricula_origen'] == 'etiqueta',
      numeroBastidor: t('numero_bastidor'),
      marca: t('marca'),
      modelo: t('modelo'),
      version: t('version'),
      categoria: t('categoria'),
      carroceria: t('carroceria'),
      color: t('color'),
      potenciaKw: n('potencia_kw'),
      cilindrada: n('cilindrada_cc'),
      combustible: t('combustible'),
      nivelEmisiones: t('nivel_emisiones'),
      medidaNeumaticos: t('medida_neumaticos'),
      mmaKg: n('mma_kg'),
      longitudMm: n('longitud_mm'),
      anchuraMm: n('anchura_mm'),
      alturaMm: n('altura_mm'),
      plazasSentado: n('plazas_sentado'),
      plazasCamilla: n('plazas_camilla'),
      contrasenaHomologacion: t('contrasena_homologacion'),
      numeroSerieTarjeta: t('numero_serie_tarjeta'),
      fechaEmision: _fecha(c['fecha_emision']),
      anioFabricacion: _entero(json['anio_fabricacion']),
      inspecciones: _inspecciones(json['inspecciones']),
      camposDudosos: _lista(json['campos_dudosos']).toSet(),
      avisos: _lista(json['avisos']),
    );
  }

  static List<InspeccionTarjetaItv> _inspecciones(Object? v) {
    if (v is! List) {
      return const <InspeccionTarjetaItv>[];
    }
    final List<InspeccionTarjetaItv> salida = <InspeccionTarjetaItv>[];
    for (final Object? i in v) {
      final DateTime? fecha = i is Map ? _fecha(i['fecha']) : null;
      if (fecha != null) {
        salida.add(InspeccionTarjetaItv(fecha: fecha, validaHasta: _fecha((i! as Map)['valida_hasta'])));
      }
    }
    return salida;
  }

  static List<String> _lista(Object? v) =>
      v is List ? v.map((Object? e) => e?.toString() ?? '').where((String s) => s.isNotEmpty).toList() : <String>[];

  static String? _texto(Object? v) {
    final String s = v?.toString().trim() ?? '';
    return s.isEmpty ? null : s;
  }

  static int? _entero(Object? v) {
    if (v is num) {
      return v.toInt();
    }
    final String digitos = (v?.toString() ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    final int? n = int.tryParse(digitos);
    return n == null || n == 0 ? null : n;
  }

  static DateTime? _fecha(Object? v) {
    final String s = v?.toString() ?? '';
    return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) ? DateTime.tryParse(s) : null;
  }
}
