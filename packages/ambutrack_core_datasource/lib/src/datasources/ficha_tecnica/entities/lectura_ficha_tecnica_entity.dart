import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Archivo de la tarjeta ITV (PDF o foto) que se manda a leer
class DocumentoFichaTecnica {
  const DocumentoFichaTecnica({required this.mediaType, required this.bytes, this.nombre});

  final String mediaType;
  final Uint8List bytes;
  final String? nombre;

  /// Tipo MIME admitido según la extensión del archivo, o null si no se admite
  static String? mediaTypeDe(String nombreArchivo) {
    final String ext = nombreArchivo.split('.').last.toLowerCase();
    return switch (ext) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
  }
}

/// Inspección anotada en el reverso de la tarjeta ITV
class InspeccionTarjetaItv extends Equatable {
  const InspeccionTarjetaItv({required this.fecha, this.validaHasta});

  final DateTime fecha;
  final DateTime? validaHasta;

  @override
  List<Object?> get props => <Object?>[fecha, validaHasta];
}

/// Datos leídos con IA de una tarjeta ITV (edge function `leer-ficha-tecnica`).
///
/// Los textos vacíos se dejan en null. Nada de esto está guardado: el
/// formulario lo usa para rellenar campos y el usuario lo revisa.
class LecturaFichaTecnicaEntity extends Equatable {
  const LecturaFichaTecnicaEntity({
    this.matricula,
    this.matriculaDeEtiqueta = false,
    this.numeroBastidor,
    this.marca,
    this.modelo,
    this.version,
    this.categoria,
    this.carroceria,
    this.color,
    this.potenciaKw,
    this.cilindrada,
    this.combustible,
    this.nivelEmisiones,
    this.medidaNeumaticos,
    this.mmaKg,
    this.longitudMm,
    this.anchuraMm,
    this.alturaMm,
    this.plazasSentado,
    this.plazasCamilla,
    this.contrasenaHomologacion,
    this.numeroSerieTarjeta,
    this.fechaEmision,
    this.anioFabricacion,
    this.inspecciones = const <InspeccionTarjetaItv>[],
    this.camposDudosos = const <String>{},
    this.avisos = const <String>[],
  });

  final String? matricula;

  /// La matrícula salió de la etiqueta con código de barras, no de la casilla
  final bool matriculaDeEtiqueta;
  final String? numeroBastidor;
  final String? marca;
  final String? modelo;
  final String? version;

  /// J (p. ej. M1SC) y J.1 (p. ej. SC AF)
  final String? categoria;
  final String? carroceria;
  final String? color;
  final int? potenciaKw;
  final int? cilindrada;
  final String? combustible;
  final String? nivelEmisiones;
  final String? medidaNeumaticos;
  final int? mmaKg;
  final int? longitudMm;
  final int? anchuraMm;
  final int? alturaMm;
  final int? plazasSentado;
  final int? plazasCamilla;
  final String? contrasenaHomologacion;
  final String? numeroSerieTarjeta;
  final DateTime? fechaEmision;

  /// Año de modelo deducido del bastidor (carácter 10 del VIN)
  final int? anioFabricacion;
  final List<InspeccionTarjetaItv> inspecciones;

  /// Nombres de campo (los de la edge function, p. ej. `matricula`) de lectura dudosa
  final Set<String> camposDudosos;
  final List<String> avisos;

  /// Potencia en CV a partir de los kW de la tarjeta
  int? get potenciaCv => potenciaKw == null ? null : (potenciaKw! * 1.35962).round();

  /// Inspección más reciente anotada en la tarjeta
  InspeccionTarjetaItv? get ultimaInspeccion {
    if (inspecciones.isEmpty) {
      return null;
    }
    return inspecciones.reduce((InspeccionTarjetaItv a, InspeccionTarjetaItv b) => a.fecha.isAfter(b.fecha) ? a : b);
  }

  /// Tipo de vehículo legible (categoría + carrocería)
  String? get tipoVehiculo {
    final String texto = <String?>[categoria, carroceria].whereType<String>().join(' · ');
    return texto.isEmpty ? null : texto;
  }

  @override
  List<Object?> get props => <Object?>[
        matricula,
        matriculaDeEtiqueta,
        numeroBastidor,
        marca,
        modelo,
        version,
        categoria,
        carroceria,
        color,
        potenciaKw,
        cilindrada,
        combustible,
        nivelEmisiones,
        medidaNeumaticos,
        mmaKg,
        longitudMm,
        anchuraMm,
        alturaMm,
        plazasSentado,
        plazasCamilla,
        contrasenaHomologacion,
        numeroSerieTarjeta,
        fechaEmision,
        anioFabricacion,
        inspecciones,
        camposDudosos,
        avisos,
      ];
}
