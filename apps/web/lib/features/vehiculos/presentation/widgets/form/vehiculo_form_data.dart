import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/utils/selector_archivo.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/vehiculos/ficha_tecnica/presentation/widgets/ficha_tecnica_form_data.dart';
import 'package:flutter/material.dart';

/// Estado editable del formulario de vehículo (crear y editar)
class VehiculoFormData {
  VehiculoFormData({VehiculoEntity? original})
      : estado = original?.estado ?? VehiculoEstado.activo,
        requiereCap = original?.requiereCap ?? false,
        numeroCarros = original?.numeroCarros,
        tieneSoporteSilla = original?.tieneSoporteSillaElectrica ?? false,
        fechaAdquisicion = original?.fechaAdquisicion,
        fechaCaducidad = original?.fechaCaducidad,
        fechaProximaItv = original?.proximaItv,
        fechaVencimientoSeguro = original?.fechaVencimientoSeguro,
        fechaUltimoMantenimiento = original?.ultimoMantenimiento,
        proximoMantenimiento = original?.proximoMantenimiento,
        matricula = TextEditingController(text: original?.matricula ?? ''),
        tipo = TextEditingController(text: original?.tipoVehiculo ?? ''),
        marca = TextEditingController(text: original?.marca ?? ''),
        modelo = TextEditingController(text: original?.modelo ?? ''),
        anio = TextEditingController(
          text: original?.anioFabricacion.toString() ?? DateTime.now().year.toString(),
        ),
        numeroSerie = TextEditingController(text: original?.numeroBastidor ?? ''),
        ubicacion = TextEditingController(text: original?.ubicacionActual ?? ''),
        kmActual = TextEditingController(
          text: original?.kmActual == null ? '0' : GestionFormParse.formatEntero(original!.kmActual),
        ),
        camillas = TextEditingController(text: original?.capacidadCamilla?.toString() ?? ''),
        sentados = TextEditingController(text: original?.capacidadPasajeros?.toString() ?? ''),
        kmProxMantenimiento = TextEditingController(
          text: GestionFormParse.formatEntero(original?.kmProximoMantenimiento),
        ),
        observaciones = TextEditingController(text: original?.observaciones ?? ''),
        ficha = FichaTecnicaFormData(original: original?.fichaTecnica);

  VehiculoEstado estado;
  bool requiereCap;
  int? numeroCarros;
  bool tieneSoporteSilla;
  DateTime? fechaAdquisicion;
  DateTime? fechaCaducidad;
  DateTime? fechaProximaItv;
  DateTime? fechaVencimientoSeguro;
  DateTime? fechaUltimoMantenimiento;
  DateTime? proximoMantenimiento;

  final TextEditingController matricula;
  final TextEditingController tipo;
  final TextEditingController marca;
  final TextEditingController modelo;
  final TextEditingController anio;
  final TextEditingController numeroSerie;
  final TextEditingController ubicacion;
  final TextEditingController kmActual;
  final TextEditingController camillas;
  final TextEditingController sentados;
  final TextEditingController kmProxMantenimiento;
  final TextEditingController observaciones;

  /// Datos técnicos de la tarjeta ITV
  final FichaTecnicaFormData ficha;

  /// Sube cada vez que se rellena desde una lectura, para recrear los campos
  /// de fecha (que guardan su propio valor inicial)
  int lecturas = 0;

  int? get camillasValue => GestionFormParse.entero(camillas.text);
  int? get sentadosValue => GestionFormParse.entero(sentados.text);
  double? get kmActualValue => GestionFormParse.entero(kmActual.text)?.toDouble();
  int? get kmProxMantenimientoValue => GestionFormParse.entero(kmProxMantenimiento.text);
  String? get ubicacionValue => _nullIfEmpty(ubicacion.text);
  String? get observacionesValue => _nullIfEmpty(observaciones.text);

  static String? _nullIfEmpty(String v) => v.trim().isEmpty ? null : v.trim();

  /// Rellena el formulario con lo leído de la tarjeta ITV y devuelve las
  /// etiquetas de los campos rellenados. No toca lo que la tarjeta no trae.
  List<String> aplicarLectura(LecturaFichaTecnicaEntity l, {required ArchivoElegido archivo}) {
    final List<String> hechos = <String>[];
    void texto(TextEditingController c, Object? v, String etiqueta) {
      if (v != null) {
        c.text = v.toString();
        hechos.add(etiqueta);
      }
    }

    texto(matricula, l.matricula, 'Matrícula');
    texto(marca, l.marca, 'Marca');
    texto(modelo, l.modelo, 'Modelo');
    texto(numeroSerie, l.numeroBastidor, 'Nº bastidor');
    texto(anio, l.anioFabricacion, 'Año');
    texto(sentados, l.plazasSentado, 'Asientos');
    texto(camillas, l.plazasCamilla, 'Camillas');
    final String carroceria = '${l.categoria ?? ''} ${l.carroceria ?? ''}';
    if (tipo.text.trim().isEmpty && carroceria.contains('SC')) {
      // SC = carrocería de ambulancia en la homologación europea
      tipo.text = 'Ambulancia';
      hechos.add('Tipo');
    }
    final DateTime? validaHasta = l.ultimaInspeccion?.validaHasta;
    if (validaHasta != null) {
      fechaProximaItv = validaHasta;
      hechos.add('Próxima ITV');
    }
    hechos.addAll(ficha.aplicar(l));
    ficha.archivoNuevo = archivo;
    lecturas++;
    return hechos;
  }

  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      matricula,
      tipo,
      marca,
      modelo,
      anio,
      numeroSerie,
      ubicacion,
      kmActual,
      camillas,
      sentados,
      kmProxMantenimiento,
      observaciones,
    ]) {
      c.dispose();
    }
    ficha.dispose();
  }
}

/// Opciones de los desplegables del formulario de vehículo
class VehiculoFormOptions {
  const VehiculoFormOptions._();

  static const List<GestionOption<VehiculoEstado>> estados = <GestionOption<VehiculoEstado>>[
    GestionOption<VehiculoEstado>(VehiculoEstado.activo, 'Activo', color: AppColors.success),
    GestionOption<VehiculoEstado>(VehiculoEstado.mantenimiento, 'Mantenimiento', color: AppColors.warning),
    GestionOption<VehiculoEstado>(VehiculoEstado.reparacion, 'Reparación', color: AppColors.error),
    GestionOption<VehiculoEstado>(VehiculoEstado.baja, 'Baja', color: AppColors.inactive),
  ];

  static const List<GestionOption<int>> carros = <GestionOption<int>>[
    GestionOption<int>(1, '1 carro'),
    GestionOption<int>(2, '2 carros'),
    GestionOption<int>(3, '3 carros'),
    GestionOption<int>(4, '4 carros'),
  ];
}
