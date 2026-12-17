import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/utils/selector_archivo.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:flutter/material.dart';

/// Estado editable de los datos técnicos (tarjeta ITV) del formulario de vehículo
class FichaTecnicaFormData {
  FichaTecnicaFormData({FichaTecnicaVehiculo? original})
      : fechaPrimeraMatriculacion = original?.fechaPrimeraMatriculacion,
        ultimaItv = original?.ultimaItv,
        fichaUrl = original?.fichaTecnicaUrl,
        version = TextEditingController(text: original?.version ?? ''),
        color = TextEditingController(text: original?.color ?? ''),
        potenciaKw = TextEditingController(text: original?.potenciaKw?.toString() ?? ''),
        cilindrada = TextEditingController(text: original?.cilindrada?.toString() ?? ''),
        combustible = TextEditingController(text: original?.tipoCombustible ?? ''),
        emisiones = TextEditingController(text: original?.nivelEmisiones ?? ''),
        neumaticos = TextEditingController(text: original?.medidaNeumaticos ?? ''),
        mma = TextEditingController(text: original?.mmaKg?.toString() ?? ''),
        longitud = TextEditingController(text: original?.longitudMm?.toString() ?? ''),
        anchura = TextEditingController(text: original?.anchuraMm?.toString() ?? ''),
        altura = TextEditingController(text: original?.alturaMm?.toString() ?? ''),
        homologacion = TextEditingController(text: original?.contrasenaHomologacion ?? ''),
        tarjeta = TextEditingController(text: original?.tarjetaItv ?? '');

  DateTime? fechaPrimeraMatriculacion;
  DateTime? ultimaItv;

  /// Documento ya guardado (null si no hay o si se ha quitado)
  String? fichaUrl;

  /// Archivo nuevo, pendiente de subir al guardar
  ArchivoElegido? archivoNuevo;

  final TextEditingController version;
  final TextEditingController color;
  final TextEditingController potenciaKw;
  final TextEditingController cilindrada;
  final TextEditingController combustible;
  final TextEditingController emisiones;
  final TextEditingController neumaticos;
  final TextEditingController mma;
  final TextEditingController longitud;
  final TextEditingController anchura;
  final TextEditingController altura;
  final TextEditingController homologacion;
  final TextEditingController tarjeta;

  /// Próxima ITV según la antigüedad (null sin fecha de matriculación)
  DateTime? get proximaItvCalculada {
    final DateTime? matriculacion = fechaPrimeraMatriculacion;
    return matriculacion == null ? null : PeriodicidadItv.proxima(matriculacion: matriculacion, ultimaItv: ultimaItv);
  }

  /// Ficha a guardar; [url] es la del documento ya subido (si lo hay)
  FichaTecnicaVehiculo toEntity({String? url}) {
    final int? kw = GestionFormParse.entero(potenciaKw.text);
    return FichaTecnicaVehiculo(
      version: _texto(version),
      color: _texto(color),
      potenciaCv: kw == null ? null : (kw * FichaTecnicaVehiculo.cvPorKw).round(),
      cilindrada: GestionFormParse.entero(cilindrada.text),
      tipoCombustible: _texto(combustible),
      nivelEmisiones: _texto(emisiones),
      medidaNeumaticos: _texto(neumaticos),
      mmaKg: GestionFormParse.entero(mma.text),
      longitudMm: GestionFormParse.entero(longitud.text),
      anchuraMm: GestionFormParse.entero(anchura.text),
      alturaMm: GestionFormParse.entero(altura.text),
      contrasenaHomologacion: _texto(homologacion),
      tarjetaItv: _texto(tarjeta),
      fechaPrimeraMatriculacion: fechaPrimeraMatriculacion,
      ultimaItv: ultimaItv,
      fichaTecnicaUrl: url ?? fichaUrl,
    );
  }

  /// Copia en el formulario lo leído de la tarjeta; devuelve las etiquetas
  /// de los campos que se han rellenado.
  List<String> aplicar(LecturaFichaTecnicaEntity l) {
    final List<String> hechos = <String>[];
    void texto(TextEditingController c, Object? v, String etiqueta) {
      if (v != null) {
        c.text = v.toString();
        hechos.add(etiqueta);
      }
    }

    texto(version, l.version, 'Versión');
    texto(color, l.color, 'Color');
    texto(potenciaKw, l.potenciaKw, 'Potencia');
    texto(cilindrada, l.cilindrada, 'Cilindrada');
    texto(combustible, l.combustible, 'Combustible');
    texto(emisiones, l.nivelEmisiones, 'Emisiones');
    texto(neumaticos, l.medidaNeumaticos, 'Neumáticos');
    texto(mma, l.mmaKg, 'MMA');
    texto(longitud, l.longitudMm, 'Longitud');
    texto(anchura, l.anchuraMm, 'Anchura');
    texto(altura, l.alturaMm, 'Altura');
    texto(homologacion, l.contrasenaHomologacion, 'Homologación');
    texto(tarjeta, l.numeroSerieTarjeta, 'Nº tarjeta ITV');
    final InspeccionTarjetaItv? ultima = l.ultimaInspeccion;
    if (ultima != null) {
      ultimaItv = ultima.fecha;
      hechos.add('Última ITV');
    }
    return hechos;
  }

  static String? _texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      version,
      color,
      potenciaKw,
      cilindrada,
      combustible,
      emisiones,
      neumaticos,
      mma,
      longitud,
      anchura,
      altura,
      homologacion,
      tarjeta,
    ]) {
      c.dispose();
    }
  }
}
