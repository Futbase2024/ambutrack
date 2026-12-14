import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:equatable/equatable.dart';

/// Vista del calendario: un mes en detalle o el año completo
enum VistaCalendario { mes, anio }

class CalendarioLaboralState extends Equatable {
  const CalendarioLaboralState({
    required this.anio,
    required this.mes,
    this.vista = VistaCalendario.mes,
    this.personal = const <PersonalEntity>[],
    this.cargandoPersonal = true,
    this.persona,
    this.cargando = false,
    this.dias = const <DateTime, DiaLaboral>{},
    this.saldos = const <SaldoAusenciaEntity>[],
    this.error,
  });

  final int anio;
  final int mes;
  final VistaCalendario vista;

  /// Plantilla para el buscador (activos primero)
  final List<PersonalEntity> personal;
  final bool cargandoPersonal;
  final PersonalEntity? persona;
  final bool cargando;

  /// Todos los días del [anio] de la [persona]
  final Map<DateTime, DiaLaboral> dias;

  /// Saldos de vacaciones y motivos con cupo del [anio]
  final List<SaldoAusenciaEntity> saldos;
  final String? error;

  List<DiaLaboral> get diasDelMes => CalendarioLaboralCalculator.delMes(dias, anio, mes);

  /// Días del periodo visible (mes o año)
  Iterable<DiaLaboral> get diasVisibles => vista == VistaCalendario.mes ? diasDelMes : dias.values;

  ResumenCalendario get resumen => ResumenCalendario.de(diasVisibles);

  CalendarioLaboralState copyWith({
    int? anio,
    int? mes,
    VistaCalendario? vista,
    List<PersonalEntity>? personal,
    bool? cargandoPersonal,
    PersonalEntity? persona,
    bool limpiarPersona = false,
    bool? cargando,
    Map<DateTime, DiaLaboral>? dias,
    List<SaldoAusenciaEntity>? saldos,
    String? error,
    bool limpiarError = false,
  }) {
    return CalendarioLaboralState(
      anio: anio ?? this.anio,
      mes: mes ?? this.mes,
      vista: vista ?? this.vista,
      personal: personal ?? this.personal,
      cargandoPersonal: cargandoPersonal ?? this.cargandoPersonal,
      persona: limpiarPersona ? null : persona ?? this.persona,
      cargando: cargando ?? this.cargando,
      dias: dias ?? this.dias,
      saldos: saldos ?? this.saldos,
      error: limpiarError ? null : error ?? this.error,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    anio,
    mes,
    vista,
    personal,
    cargandoPersonal,
    persona,
    cargando,
    dias,
    saldos,
    error,
  ];
}
