import 'dart:math' as math;

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_edicion_cubit.dart';
import 'package:material_ui/material_ui.dart';

/// Deficiencia en edición (con su controlador de texto)
class ItsDeficienciaEdit {
  ItsDeficienciaEdit({ItsDeficiencia? original})
      : descripcion = TextEditingController(text: original?.descripcion ?? ''),
        gravedad = original?.gravedad ?? ItsGravedad.leve,
        subsanada = original?.subsanada ?? false,
        fechaSubsanacion = original?.fechaSubsanacion;

  final TextEditingController descripcion;
  ItsGravedad gravedad;
  bool subsanada;
  DateTime? fechaSubsanacion;

  bool get vacia => descripcion.text.trim().isEmpty;

  ItsDeficiencia toEntity() => ItsDeficiencia(
        descripcion: descripcion.text.trim(),
        gravedad: gravedad,
        subsanada: subsanada,
        fechaSubsanacion: subsanada ? (fechaSubsanacion ?? DateTime.now()) : null,
      );

  void dispose() => descripcion.dispose();
}

/// Estado editable del formulario de ITS (crear y editar)
class ItsFormData {
  ItsFormData({required this.intervaloActual, VehiculoItsEntity? original})
      : fechaInspeccion = original?.fechaInspeccion ?? _hoy(),
        resultado = original?.resultado ?? ItsResultado.favorable,
        fechaVencimiento = original?.fechaVencimiento,
        vencimientoManual = original != null,
        documentoPath = original?.documentoPath,
        entidad = TextEditingController(text: original?.entidadCertificadora ?? ''),
        numero = TextEditingController(text: original?.numeroCertificado ?? ''),
        observaciones = TextEditingController(text: original?.observaciones ?? ''),
        intervalo = TextEditingController(text: '$intervaloActual'),
        deficiencias = <ItsDeficienciaEdit>[
          for (final ItsDeficiencia d in original?.deficiencias ?? const <ItsDeficiencia>[])
            ItsDeficienciaEdit(original: d),
        ] {
    if (original == null) {
      recalcularVencimiento();
    }
  }

  /// Intervalo del vehículo al abrir el formulario
  final int intervaloActual;

  DateTime fechaInspeccion;
  ItsResultado resultado;
  DateTime? fechaVencimiento;

  /// El usuario ha tocado la fecha de vencimiento: no se recalcula sola
  bool vencimientoManual;

  /// Certificado ya guardado y certificado nuevo pendiente de subir
  final String? documentoPath;
  ItsCertificadoNuevo? certificado;

  final TextEditingController entidad;
  final TextEditingController numero;
  final TextEditingController observaciones;
  final TextEditingController intervalo;
  final List<ItsDeficienciaEdit> deficiencias;

  static DateTime _hoy() {
    final DateTime n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool get esDesfavorable => resultado == ItsResultado.desfavorable;

  int? get intervaloValue => int.tryParse(intervalo.text.trim());

  /// Nuevo intervalo si ha cambiado (null si es el mismo o no es válido)
  int? get intervaloCambiado {
    final int? v = intervaloValue;
    return v != null && v != intervaloActual ? v : null;
  }

  static String? _texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  /// Suma [meses] a [fecha] ajustando el día al último del mes si hace falta
  static DateTime sumarMeses(DateTime fecha, int meses) {
    final DateTime primero = DateTime(fecha.year, fecha.month + meses);
    final int ultimoDia = DateTime(primero.year, primero.month + 1, 0).day;
    return DateTime(primero.year, primero.month, math.min(fecha.day, ultimoDia));
  }

  /// Fecha de inspección + intervalo (salvo que el usuario la haya fijado a mano)
  void recalcularVencimiento() {
    final int? meses = intervaloValue;
    if (esDesfavorable || vencimientoManual || meses == null || meses < 1) {
      return;
    }
    fechaVencimiento = sumarMeses(fechaInspeccion, meses);
  }

  VehiculoItsEntity toEntity({required String vehiculoId, VehiculoItsEntity? original}) {
    return VehiculoItsEntity(
      id: original?.id ?? '',
      vehiculoId: vehiculoId,
      fechaInspeccion: fechaInspeccion,
      resultado: resultado,
      entidadCertificadora: entidad.text.trim(),
      numeroCertificado: _texto(numero),
      documentoPath: documentoPath,
      fechaVencimiento: esDesfavorable ? null : fechaVencimiento,
      deficiencias: <ItsDeficiencia>[
        for (final ItsDeficienciaEdit d in deficiencias)
          if (!d.vacia) d.toEntity(),
      ],
      observaciones: _texto(observaciones),
    );
  }

  void dispose() {
    entidad.dispose();
    numero.dispose();
    observaciones.dispose();
    intervalo.dispose();
    for (final ItsDeficienciaEdit d in deficiencias) {
      d.dispose();
    }
  }
}

/// Opciones de los desplegables del formulario de ITS
class ItsFormOptions {
  const ItsFormOptions._();

  static const List<GestionOption<ItsResultado>> resultados = <GestionOption<ItsResultado>>[
    GestionOption<ItsResultado>(ItsResultado.favorable, 'Favorable', color: AppColors.success),
    GestionOption<ItsResultado>(
      ItsResultado.favorableConDeficiencias,
      'Favorable con deficiencias',
      color: AppColors.warning,
    ),
    GestionOption<ItsResultado>(ItsResultado.desfavorable, 'Desfavorable', color: AppColors.error),
  ];

  static const List<GestionOption<ItsGravedad>> gravedades = <GestionOption<ItsGravedad>>[
    GestionOption<ItsGravedad>(ItsGravedad.leve, 'Leve', color: AppColors.warning),
    GestionOption<ItsGravedad>(ItsGravedad.grave, 'Grave', color: AppColors.error),
  ];
}
