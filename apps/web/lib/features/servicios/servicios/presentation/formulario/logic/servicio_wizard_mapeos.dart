import 'package:ambutrack_web/features/servicios/domain/entities/configuracion_dia.dart';
import 'package:ambutrack_web/features/servicios/domain/entities/configuracion_modalidad.dart';
import 'package:ambutrack_web/features/servicios/domain/entities/dia_semana.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/formulario/models/modalidad_servicio.dart';
import 'package:flutter/material.dart';

// Helpers puros del asistente de servicios (extraídos sin cambios de lógica).

/// Mapea ModalidadServicio (sistema viejo) a TipoRecurrencia (sistema nuevo)
TipoRecurrencia modalidadToTipoRecurrencia(ModalidadServicio modalidad) {
  switch (modalidad) {
    case ModalidadServicio.unico:
      return TipoRecurrencia.unico;
    case ModalidadServicio.semanal:
    case ModalidadServicio.semanasAlternas:
      return TipoRecurrencia.semanal;
    case ModalidadServicio.diasAlternos:
      return TipoRecurrencia.diasAlternos;
    case ModalidadServicio.mensual:
      return TipoRecurrencia.mensual;
    case ModalidadServicio.especifico:
      return TipoRecurrencia.fechasEspecificas;
    case ModalidadServicio.diario:
      return TipoRecurrencia.diario;
  }
}

/// Mapea TipoRecurrencia (sistema nuevo) a ModalidadServicio (sistema viejo)
ModalidadServicio tipoRecurrenciaToModalidad(TipoRecurrencia tipo) {
  switch (tipo) {
    case TipoRecurrencia.unico:
      return ModalidadServicio.unico;
    case TipoRecurrencia.semanal:
      return ModalidadServicio.semanal;
    case TipoRecurrencia.diasAlternos:
      return ModalidadServicio.diasAlternos;
    case TipoRecurrencia.mensual:
      return ModalidadServicio.mensual;
    case TipoRecurrencia.fechasEspecificas:
      return ModalidadServicio.especifico;
    case TipoRecurrencia.diario:
      return ModalidadServicio.diario;
  }
}

/// Extrae de la configuración del paso 2 los días de semana, días del mes y
/// fechas específicas seleccionados (estructuras legacy usadas en la revisión).
void extraerSeleccionesDeConfiguracion({
  required Map<String, dynamic> configuracion,
  required ModalidadServicio modalidad,
  required Set<int> diasSemana,
  required Set<int> diasMes,
  required Set<DateTime> fechasEspecificas,
}) {
  // ✅ Extraer días de semana de la configuración para modalidades semanales
  if (modalidad == ModalidadServicio.semanal || modalidad == ModalidadServicio.semanasAlternas) {
    diasSemana.clear();
    final List<dynamic>? dias = configuracion['dias'] as List<dynamic>?;
    if (dias != null) {
      for (final dynamic diaData in dias) {
        if (diaData is Map<String, dynamic>) {
          final int? diaSemanaIndex = diaData['dia_semana'] as int?;
          if (diaSemanaIndex != null) {
            diasSemana.add(diaSemanaIndex);
          }
        }
      }
      debugPrint('📅 Días de semana extraídos: $diasSemana');
    }
  }

  // ✅ Extraer días del mes de la configuración para modalidad mensual
  if (modalidad == ModalidadServicio.mensual) {
    diasMes.clear();
    final List<dynamic>? dias = configuracion['dias'] as List<dynamic>?;
    if (dias != null) {
      for (final dynamic diaData in dias) {
        if (diaData is Map<String, dynamic>) {
          final int? diaMesNum = diaData['dia_mes'] as int?;
          if (diaMesNum != null) {
            diasMes.add(diaMesNum);
          }
        }
      }
      debugPrint('📅 Días del mes extraídos: $diasMes');
    }
  }

  // ✅ Extraer fechas específicas de la configuración
  if (modalidad == ModalidadServicio.especifico) {
    fechasEspecificas.clear();
    final List<dynamic>? fechas = configuracion['fechas'] as List<dynamic>?;
    if (fechas != null) {
      for (final dynamic fechaData in fechas) {
        if (fechaData is Map<String, dynamic>) {
          final String? fechaStr = fechaData['fecha'] as String?;
          if (fechaStr != null) {
            try {
              fechasEspecificas.add(DateTime.parse(fechaStr));
            } catch (e) {
              debugPrint('⚠️ Error parseando fecha: $fechaStr - $e');
            }
          }
        }
      }
      debugPrint('📅 Fechas específicas extraídas: $fechasEspecificas');
    }
  }
}

/// Configuración del paso 2 para editar un servicio de **días alternos**.
///
/// En la BD esta modalidad es "cada N días" (`intervalo_dias`) desde la fecha de
/// inicio, sin día de la semana: un traslado puede caer cualquier día. Por eso se
/// reconstruye con los 7 días activos, en semanas pares e impares, a la hora guardada.
Map<String, dynamic> configuracionDiasAlternosParaEdicion({
  required TimeOfDay? horaIda,
  required int tiempoEspera,
  required bool vuelta,
}) {
  List<Map<String, dynamic>> semana() => DiaSemana.values
      .map(
        (DiaSemana dia) => ConfiguracionDia.semanal(
          diaSemana: dia,
          ida: true,
          horaIda: horaIda,
          tiempoEspera: tiempoEspera,
          vuelta: vuelta,
        ).toJson(),
      )
      .toList();
  return <String, dynamic>{'pares': semana(), 'impares': semana()};
}

/// Configuración del paso 2 para editar un servicio **semanal o de semanas alternas**
/// a partir de los días de la semana guardados (`dias_semana`).
Map<String, dynamic> configuracionSemanalParaEdicion({
  required Iterable<int> diasSemana,
  required TimeOfDay? horaIda,
  required int tiempoEspera,
  required bool vuelta,
}) {
  return <String, dynamic>{
    'dias': diasSemana
        .map(
          (int dia) => ConfiguracionDia.semanal(
            diaSemana: DiaSemana.fromValor(dia),
            ida: true,
            horaIda: horaIda,
            tiempoEspera: tiempoEspera,
            vuelta: vuelta,
          ).toJson(),
        )
        .toList(),
  };
}
