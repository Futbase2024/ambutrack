import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/preferencias_rejilla/preferencias_rejilla_store.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report.dart';
import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report_excel.dart';
import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report_pdf.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_column.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_layout.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/export/vehiculo_export_options.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/export/vehiculo_ficha_data.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/export/vehiculo_report_km.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/export/vehiculo_reports.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_gestion_columns.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Abre el diálogo para exportar vehículos a PDF o Excel.
///
/// [vehiculos] son los visibles (filtrados y ordenados) y [seleccionado]
/// el vehículo marcado en la rejilla, si lo hay.
Future<void> showVehiculoExportDialog(
  BuildContext context, {
  required List<VehiculoEntity> vehiculos,
  required VehiculoEntity? seleccionado,
  List<VehiculoEntity> marcados = const <VehiculoEntity>[],
  required String filtros,
  VehiculoExportAlcance? alcance,
}) {
  final VehiculoFichaLoader loader = VehiculoFichaLoader.of(context);
  // Configuración de columnas de la rejilla (orden y ocultas) para imprimir igual que se ve
  final GestionGridLayout layout =
      GestionGridPrefs.fromJson(PreferenciasRejillaStore.instance.cached(kVehiculoGridLayoutKey)).layout;
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => VehiculoExportDialog(
      vehiculos: vehiculos,
      marcados: marcados,
      seleccionado: seleccionado,
      filtros: filtros,
      loader: loader,
      layout: layout,
      alcanceInicial: alcance ?? (seleccionado != null ? VehiculoExportAlcance.ficha : VehiculoExportAlcance.listado),
    ),
  );
}

/// Diálogo de exportación: qué exportar (listado, ficha, informe completo) y en qué formato
class VehiculoExportDialog extends StatefulWidget {
  const VehiculoExportDialog({
    required this.vehiculos,
    required this.marcados,
    required this.seleccionado,
    required this.filtros,
    required this.loader,
    required this.layout,
    required this.alcanceInicial,
    super.key,
  });

  final List<VehiculoEntity> vehiculos;

  /// Vehículos marcados con la casilla (en el orden de la rejilla)
  final List<VehiculoEntity> marcados;
  final VehiculoEntity? seleccionado;
  final String filtros;
  final VehiculoFichaLoader loader;

  /// Configuración de columnas de la rejilla (orden y columnas ocultas)
  final GestionGridLayout layout;
  final VehiculoExportAlcance alcanceInicial;

  @override
  State<VehiculoExportDialog> createState() => _VehiculoExportDialogState();
}

class _VehiculoExportDialogState extends State<VehiculoExportDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  /// Columnas exportables en el orden de la rejilla
  late final List<GestionColumn<VehiculoEntity>> _exportables = <GestionColumn<VehiculoEntity>>[
    for (final int i in widget.layout.orderedIndexes(vehiculoGestionColumns))
      if (vehiculoGestionColumns[i].exportValue != null) vehiculoGestionColumns[i],
  ];

  /// Marcadas de inicio: las visibles en la rejilla
  late Set<int> _columnas = <int>{
    for (int i = 0; i < _exportables.length; i++)
      if (!widget.layout.isHidden(_exportables[i])) i,
  };
  late VehiculoExportAlcance _alcance = widget.alcanceInicial;

  /// El listado sale en horizontal por defecto; la ficha, en vertical
  late bool _horizontal = widget.alcanceInicial == VehiculoExportAlcance.listado;
  VehiculoExportFormato _formato = VehiculoExportFormato.pdfImprimir;

  /// Exportar solo los vehículos marcados (por defecto, si hay alguno)
  late bool _soloMarcados = widget.marcados.isNotEmpty;

  List<VehiculoEntity> get _vehiculos => _soloMarcados ? widget.marcados : widget.vehiculos;

  String get _filtros {
    final int n = widget.marcados.length;
    return _soloMarcados ? 'Selección: $n ${n == 1 ? 'vehículo marcado' : 'vehículos marcados'}' : widget.filtros;
  }
  bool _exportando = false;
  double? _progreso;

  Future<void> _exportar() async {
    if (_usaColumnas && _columnas.isEmpty) {
      return;
    }
    setState(() {
      _exportando = true;
      _progreso = null;
    });
    try {
      final List<GestionReport> reports = (await _informes())
          .map((GestionReport r) => r.withOrientation(landscape: _horizontal))
          .toList();
      final String nombre = _nombreArchivo();
      switch (_formato) {
        case VehiculoExportFormato.pdfImprimir:
          await GestionReportPdf.imprimir(reports, fileName: nombre);
        case VehiculoExportFormato.pdfDescargar:
          await GestionReportPdf.descargar(reports, fileName: nombre);
        case VehiculoExportFormato.excel:
          await GestionReportExcel.descargar(reports, fileName: nombre);
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('❌ VehiculoExportDialog: $e');
      if (!mounted) {
        return;
      }
      setState(() => _exportando = false);
      await showResultDialog(
        context: context,
        title: 'Error al exportar',
        message: 'No se pudo generar el documento.',
        details: e.toString(),
        type: ResultType.error,
      );
    }
  }

  /// Columnas de la rejilla marcadas por el usuario, en el mismo orden que en la rejilla
  List<GestionColumn<VehiculoEntity>> get _columnasElegidas => <GestionColumn<VehiculoEntity>>[
        for (int i = 0; i < _exportables.length; i++)
          if (_columnas.contains(i)) _exportables[i],
      ];

  /// Alcances que usan las columnas de la rejilla
  bool get _usaColumnas =>
      _alcance == VehiculoExportAlcance.listado || _alcance == VehiculoExportAlcance.kilometraje;

  Future<List<GestionReport>> _informes() async {
    final bool excel = _formato == VehiculoExportFormato.excel;
    switch (_alcance) {
      case VehiculoExportAlcance.listado:
        return <GestionReport>[
          VehiculoReports.listado(
            _vehiculos,
            filtros: _filtros,
            todosLosDatos: excel,
            columnas: _columnasElegidas,
          ),
        ];
      case VehiculoExportAlcance.ficha:
        final List<VehiculoFichaData> datos = await widget.loader.cargar(<VehiculoEntity>[widget.seleccionado!]);
        return <GestionReport>[VehiculoReports.ficha(datos.first)];
      case VehiculoExportAlcance.completo:
        final List<VehiculoFichaData> datos = await widget.loader.cargar(
          _vehiculos,
          onProgress: (double p) => mounted ? setState(() => _progreso = p) : null,
        );
        return excel
            ? <GestionReport>[VehiculoReports.completoExcel(datos, filtros: _filtros)]
            : datos.map(VehiculoReports.ficha).toList();
      case VehiculoExportAlcance.kilometraje:
        return <GestionReport>[
          VehiculoReportKm.resumen(_vehiculos, filtros: _filtros, columnas: _columnasElegidas),
        ];
    }
  }

  String _nombreArchivo() {
    final String fecha = DateFormat('yyyyMMdd').format(DateTime.now());
    return switch (_alcance) {
      VehiculoExportAlcance.listado => 'Vehiculos_listado_$fecha',
      VehiculoExportAlcance.ficha => 'Vehiculo_${widget.seleccionado!.matricula}_$fecha',
      VehiculoExportAlcance.completo => 'Vehiculos_informe_completo_$fecha',
      VehiculoExportAlcance.kilometraje => 'Vehiculos_kilometraje_$fecha',
    };
  }

  @override
  Widget build(BuildContext context) {
    return GestionFormDialog(
      title: 'Exportar vehículos',
      icon: Icons.file_download_outlined,
      formKey: _formKey,
      isSaving: _exportando,
      saveLabel: _exportando ? 'Generando...' : 'Exportar',
      onSave: _exportar,
      children: <Widget>[
        VehiculoExportOptions(
          alcance: _alcance,
          formato: _formato,
          totalVehiculos: _vehiculos.length,
          totalRejilla: widget.vehiculos.length,
          totalMarcados: widget.marcados.length,
          soloMarcados: _soloMarcados,
          onSoloMarcados: (bool v) => setState(() => _soloMarcados = v),
          seleccionado: widget.seleccionado,
          filtros: _filtros,
          enabled: !_exportando,
          onAlcance: (VehiculoExportAlcance a) => setState(() {
            _alcance = a;
            _horizontal = a == VehiculoExportAlcance.listado || a == VehiculoExportAlcance.kilometraje;
          }),
          onFormato: (VehiculoExportFormato f) => setState(() => _formato = f),
          horizontal: _horizontal,
          onHorizontal: (bool h) => setState(() => _horizontal = h),
          columnLabels: <String>[for (final GestionColumn<VehiculoEntity> c in _exportables) c.label],
          columnas: _columnas,
          onColumnas: (Set<int> c) => setState(() => _columnas = c),
        ),
        if (_exportando) VehiculoExportProgress(progreso: _progreso, alcance: _alcance),
      ],
    );
  }
}
