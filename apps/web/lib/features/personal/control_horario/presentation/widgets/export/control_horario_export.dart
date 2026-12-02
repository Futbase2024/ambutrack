import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_pdf/ambutrack_pdf.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report_excel.dart';
import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report_pdf.dart';
import 'package:ambutrack_web/features/administracion/multicentro/domain/repositories/empresas_tenant_repository.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/export/control_horario_reports.dart';
import 'package:flutter/foundation.dart';

/// Informes del control horario: registro de jornada (PDF legal), Excel y PDF de resumen
abstract final class ControlHorarioExport {
  /// Registro de jornada mensual (una hoja por persona)
  static Future<void> registroJornada({
    required ControlHorarioPeriodo periodo,
    required List<ResumenPersona> personas,
  }) async {
    final EmpresaParte empresa = await _empresa();
    final List<RegistroJornadaData> registros = <RegistroJornadaData>[
      for (final ResumenPersona r in personas) _registro(periodo, r, empresa),
    ];
    final String quien = personas.length == 1 ? personas.first.personal.nombreCompleto : 'plantilla';
    await RegistroJornadaPdf.imprimir(
      registros,
      nombreArchivo: 'registro_jornada_${_slug(quien)}_${periodo.desde.year}_${periodo.desde.month}',
    );
  }

  /// Libro Excel con jornadas, resumen, horas extra y puntualidad
  static Future<void> excel(ControlHorarioPeriodo periodo) {
    return GestionReportExcel.descargar(
      ControlHorarioReports.todos(periodo),
      fileName: 'control_horario_${periodo.desde.year}_${periodo.desde.month}',
    );
  }

  /// PDF de resumen (sin el detalle diario)
  static Future<void> pdfResumen(ControlHorarioPeriodo periodo) {
    return GestionReportPdf.imprimir(
      ControlHorarioReports.resumenes(periodo),
      fileName: 'control_horario_resumen_${periodo.desde.year}_${periodo.desde.month}',
    );
  }

  static Future<EmpresaParte> _empresa() async {
    try {
      final List<EmpresaTenantEntity> empresas = await getIt<EmpresasTenantRepository>().getAll();
      final EmpresaTenantEntity? e = empresas.where((EmpresaTenantEntity e) => e.activo).firstOrNull;
      return await ParteDiarioPdf.empresaDesde(e);
    } catch (e) {
      debugPrint('⚠️ ControlHorarioExport: sin datos de empresa ($e)');
      return const EmpresaParte(nombre: '');
    }
  }

  static RegistroJornadaData _registro(ControlHorarioPeriodo periodo, ResumenPersona r, EmpresaParte empresa) {
    final Map<String, JornadaDia> porDia = <String, JornadaDia>{
      for (final JornadaDia j in periodo.dePersona(r.personal.id)) '${j.fecha.month}-${j.fecha.day}': j,
    };
    final List<FilaRegistroJornada> filas = <FilaRegistroJornada>[];
    for (DateTime d = periodo.desde; !d.isAfter(periodo.hasta); d = DateTime(d.year, d.month, d.day + 1)) {
      final JornadaDia? j = porDia['${d.month}-${d.day}'];
      filas.add(
        FilaRegistroJornada(
          dia: '${JornadaFormato.diasCortos[d.weekday - 1]} ${d.day.toString().padLeft(2, '0')}',
          entrada: j == null ? '' : _hora(j.entrada),
          salida: j == null ? '' : _hora(j.salida),
          horas: j == null || j.trabajado == Duration.zero ? '' : JornadaFormato.duracion(j.trabajado),
          observaciones: j == null ? '' : _observaciones(j),
          festivo: d.weekday >= DateTime.saturday,
        ),
      );
    }
    return RegistroJornadaData(
      empresa: empresa,
      trabajador: r.personal.nombreCompleto.toUpperCase(),
      dni: r.personal.dni ?? '',
      categoria: (r.personal.categoria ?? '').toUpperCase(),
      periodo: JornadaFormato.mes(periodo.desde).toUpperCase(),
      filas: filas,
      totalHoras: JornadaFormato.duracion(r.trabajado),
      totalPlanificado: JornadaFormato.duracion(r.planificado),
      horasExtra: JornadaFormato.duracion(r.extra),
    );
  }

  static String _hora(DateTime? d) => d == null ? '' : JornadaFormato.hora(d);

  static String _observaciones(JornadaDia j) {
    final List<String> obs = <String>[
      if (j.ausencia != null) j.ausencia!.motivo.toUpperCase(),
      if (j.tramos.length > 1) '${j.tramos.length} tramos',
      for (final IncidenciaJornada i in j.incidencias)
        if (i.tipo != TipoIncidenciaJornada.retraso && i.tipo != TipoIncidenciaJornada.salidaAnticipada)
          if (i.resuelta && i.resolucion != null)
            '${i.tipo.etiqueta} (${i.resolucion!.accion.etiqueta})'
          else
            i.tipo.etiqueta,
    ];
    return obs.join(' · ');
  }

  static String _slug(String s) => s.trim().toLowerCase().replaceAll(RegExp('[^a-z0-9áéíóúñü]+'), '_');
}
