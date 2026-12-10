import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'parte_diario_data.dart';
import 'pdf_componentes.dart';
import 'pdf_estilos.dart';

/// Punto revisado, sí, no, observaciones
const List<ColumnaPdf> _columnas = <ColumnaPdf>[
  (flex: 38, titulo: 'CONTROLES', centrada: false),
  (flex: 7, titulo: 'SÍ', centrada: true),
  (flex: 7, titulo: 'NO', centrada: true),
  (flex: 48, titulo: 'OBSERVACIONES', centrada: false),
];

/// Hoja 2: "Revisión del vehículo" con el checklist del inicio de turno
class HojaRevisionVehiculo {
  const HojaRevisionVehiculo._();

  static pw.Page pagina({required ParteDiarioData parte, required String generado}) {
    final double alto = parte.checklist.length > 24 ? 16 : 20;
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(PdfEstilos.margen),
      build: (pw.Context context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          PdfComponentes.cabecera(parte.empresa, 'Revisión vehículo inicio de turno'),
          pw.SizedBox(height: 8),
          PdfComponentes.filaCampos(<(String, String)>[
            ('FECHA DE LA REVISIÓN', parte.fecha),
            ('VEHÍCULO', parte.matricula),
            ('REALIZADO POR', parte.tecnico),
          ]),
          PdfComponentes.filaCampos(<(String, String)>[
            ('KM', parte.kmEntrada),
            ('COMBUSTIBLE', parte.combustible),
            ('DECLARACIÓN DE APTITUD', parte.declaracionAptitud ? 'SÍ' : 'NO'),
          ]),
          pw.SizedBox(height: 8),
          _tabla(parte.checklist, alto),
          pw.SizedBox(height: 12),
          PdfComponentes.cajaTexto(titulo: 'OTRAS INCIDENCIAS', lineas: parte.otrasIncidencias, alturaMinima: 60),
          pw.Spacer(),
          PdfComponentes.pie(generado, context),
        ],
      ),
    );
  }

  static pw.Widget _tabla(List<ChecklistParte> items, double alto) {
    return PdfComponentes.marco(
      pw.Column(
        children: <pw.Widget>[
          PdfComponentes.cabeceraTabla(_columnas),
          for (int i = 0; i < items.length; i++)
            PdfComponentes.filaTabla(columnas: _columnas, celdas: _celdas(items[i]), indice: i, alto: alto),
        ],
      ),
    );
  }

  static List<pw.Widget> _celdas(ChecklistParte item) {
    pw.Widget marca(bool visible) =>
        pw.Text(visible ? 'X' : '', style: PdfEstilos.etiqueta.copyWith(fontSize: 8));
    return <pw.Widget>[
      pw.Text(item.nombre, style: PdfEstilos.etiqueta.copyWith(fontSize: 7), maxLines: 2),
      marca(item.correcto),
      marca(!item.correcto),
      pw.Text(item.observacion ?? '', style: PdfEstilos.celda, maxLines: 2),
    ];
  }
}
