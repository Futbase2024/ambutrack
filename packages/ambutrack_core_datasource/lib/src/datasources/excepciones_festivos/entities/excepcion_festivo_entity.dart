import 'package:ambutrack_core_datasource/src/core/base_entity.dart';

/// Entidad de dominio para Excepciones y Festivos del cuadrante
class ExcepcionFestivoEntity extends BaseEntity {
  const ExcepcionFestivoEntity({
    required super.id,
    required this.nombre,
    required this.fecha,
    required this.tipo,
    this.descripcion,
    this.afectaDotaciones = true,
    this.repetirAnualmente = false,
    this.ambito = ambitoNacional,
    required this.activo,
    required super.createdAt,
    required super.updatedAt,
    this.createdBy,
    this.updatedBy,
  });

  /// Nombre del festivo o excepción (ej: "Navidad", "Día del Trabajador")
  final String nombre;

  /// Fecha de la excepción/festivo
  final DateTime fecha;

  /// Tipo de excepción (FESTIVO, EXCEPCION, ESPECIAL)
  final String tipo;

  /// Descripción adicional
  final String? descripcion;

  /// Si afecta a las dotaciones normales (modificar comportamiento)
  final bool afectaDotaciones;

  /// Si se repite automáticamente cada año
  final bool repetirAnualmente;

  /// Ámbito del festivo (NACIONAL, REGIONAL, LOCAL)
  final String ambito;

  /// Estado activo/inactivo
  final bool activo;

  /// ID del usuario que creó el registro
  final String? createdBy;

  /// ID del usuario que actualizó el registro
  final String? updatedBy;

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'nombre': nombre,
      'fecha': fecha.toIso8601String(),
      'tipo': tipo,
      'descripcion': descripcion,
      'afecta_dotaciones': afectaDotaciones,
      'repetir_anualmente': repetirAnualmente,
      'ambito': ambito,
      'activo': activo,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'created_by': createdBy,
      'updated_by': updatedBy,
    };
  }

  @override
  List<Object?> get props => [
        id,
        nombre,
        fecha,
        tipo,
        descripcion,
        afectaDotaciones,
        repetirAnualmente,
        ambito,
        activo,
        createdAt,
        updatedAt,
        createdBy,
        updatedBy,
      ];

  /// Copia la entidad con los campos especificados
  @override
  ExcepcionFestivoEntity copyWith({
    String? id,
    String? nombre,
    DateTime? fecha,
    String? tipo,
    String? descripcion,
    bool? afectaDotaciones,
    bool? repetirAnualmente,
    String? ambito,
    bool? activo,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? updatedBy,
  }) {
    return ExcepcionFestivoEntity(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      fecha: fecha ?? this.fecha,
      tipo: tipo ?? this.tipo,
      descripcion: descripcion ?? this.descripcion,
      afectaDotaciones: afectaDotaciones ?? this.afectaDotaciones,
      repetirAnualmente: repetirAnualmente ?? this.repetirAnualmente,
      ambito: ambito ?? this.ambito,
      activo: activo ?? this.activo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  /// Tipos de excepción disponibles
  static const String tipoFestivo = 'FESTIVO';
  static const String tipoExcepcion = 'EXCEPCION';
  static const String tipoEspecial = 'ESPECIAL';

  /// Lista de tipos válidos
  static const List<String> tiposValidos = <String>[
    tipoFestivo,
    tipoExcepcion,
    tipoEspecial,
  ];

  /// Ámbitos del festivo
  static const String ambitoNacional = 'NACIONAL';
  static const String ambitoRegional = 'REGIONAL';
  static const String ambitoLocal = 'LOCAL';

  /// Lista de ámbitos válidos
  static const List<String> ambitosValidos = <String>[
    ambitoNacional,
    ambitoRegional,
    ambitoLocal,
  ];

  /// Si es un festivo activo (no una excepción de dotaciones)
  bool get esFestivoActivo => activo && tipo.toUpperCase() == tipoFestivo;

  /// Festivos nacionales y regionales que caen en domingo se disfrutan el lunes
  bool get seTrasladaSiDomingo => tipo.toUpperCase() == tipoFestivo && ambito.toUpperCase() != ambitoLocal;

  /// Si la fecha (o su día y mes, en los anuales) coincide con [dia]
  bool coincideCon(DateTime dia) => _coincide(fecha, repetirAnualmente, dia);

  /// Si el festivo se disfruta en [dia], con el traslado de domingo a lunes
  bool aplicaEn(DateTime dia) =>
      festivoAplica(fecha: fecha, anual: repetirAnualmente, trasladaSiDomingo: seTrasladaSiDomingo, dia: dia);

  /// Regla común (misma que `fn_festivo_aplica` en BD): si [trasladaSiDomingo],
  /// el festivo que cae en domingo no cuenta ese día sino el lunes siguiente
  static bool festivoAplica({
    required DateTime fecha,
    required bool anual,
    required bool trasladaSiDomingo,
    required DateTime dia,
  }) {
    if (!trasladaSiDomingo) {
      return _coincide(fecha, anual, dia);
    }
    if (dia.weekday == DateTime.sunday) {
      return false;
    }
    final bool trasladado =
        dia.weekday == DateTime.monday && _coincide(fecha, anual, DateTime(dia.year, dia.month, dia.day - 1));
    return trasladado || _coincide(fecha, anual, dia);
  }

  static bool _coincide(DateTime fecha, bool anual, DateTime dia) =>
      fecha.month == dia.month && fecha.day == dia.day && (anual || fecha.year == dia.year);

  /// Día en que se disfruta en [anio] (null si no cae ese año)
  DateTime? fechaEfectivaEn(int anio) {
    if (!repetirAnualmente && fecha.year != anio) {
      return null;
    }
    final DateTime base = DateTime(anio, fecha.month, fecha.day);
    if (base.month != fecha.month) {
      return null; // 29 de febrero en año no bisiesto
    }
    return seTrasladaSiDomingo && base.weekday == DateTime.sunday ? DateTime(anio, base.month, base.day + 1) : base;
  }
}
