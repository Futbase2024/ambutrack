import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'parte_diario_data.dart';
import 'pdf_componentes.dart';
import 'pdf_estilos.dart';

/// Filas de servicios por hoja (como el parte en papel)
const int filasPorHoja = 17;

const double _altoFila = 22;

/// Paciente, domicilio, trayecto y las 5 horas de estado del traslado
const List<ColumnaPdf> _columnas = <ColumnaPdf>[
  (flex: 21, titulo: 'NOMBRE PACIENTE', centrada: false),
  (flex: 17, titulo: 'DOMICILIO', centrada: false),
  (flex: 28, titulo: 'TRAYECTO (ORIGEN / DESTINO)', centrada: false),
  (flex: 7, titulo: 'RECIB.', centrada: true),
  (flex: 7, titulo: 'EN\nORIGEN', centrada: true),
  (flex: 7, titulo: 'A\nBORDO', centrada: true),
  (flex: 7, titulo: 'EN\nDESTINO', centrada: true),
  (flex: 6, titulo: 'FIN', centrada: true),
];

/// Hoja 1: "Registro prestaciones de servicios".
///
/// [servicios] son las filas de esta hoja (máx. [filasPorHoja]); la caja de
/// incidencias y los P-10 solo se pintan en la última hoja ([ultima]).
class HojaServicios {
  const HojaServicios._();

  static pw.Page pagina({
    required ParteDiarioData parte,
    required List<ServicioParte> servicios,
    required bool ultima,
    required String generado,
  }) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(PdfEstilos.margen),
      build: (pw.Context context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          PdfComponentes.cabecera(parte.empresa, 'Registro prestaciones de servicios'),
          pw.SizedBox(height: 8),
          _datosTurno(parte),
          _revisado(parte.revisadoControles),
          pw.SizedBox(height: 10),
          _tabla(servicios),
          pw.SizedBox(height: 10),
          if (ultima) ...<pw.Widget>[
            PdfComponentes.cajaTexto(titulo: 'INCIDENCIAS SERVICIOS / VEHÍCULO', lineas: parte.incidencias),
            pw.SizedBox(height: 10),
            pw.SizedBox(width: 280, child: PdfComponentes.campo('NÚMEROS DE P-10 ENTREGADOS', parte.numerosP10)),
          ],
          pw.Spacer(),
          PdfComponentes.pie(generado, context),
        ],
      ),
    );
  }

  static pw.Widget _datosTurno(ParteDiarioData p) {
    final String tecnico = p.rol.isEmpty ? p.tecnico : '${p.tecnico} (${p.rol})';
    return pw.Column(
      children: <pw.Widget>[
        PdfComponentes.filaCampos(
          <(String, String)>[
            ('TÉCNICO', tecnico),
            ('MATRÍCULA', p.matricula),
            ('FECHA', p.fecha),
            ('COMPAÑERO', p.companero),
          ],
          flex: const <int>[4, 3, 2, 3],
        ),
        PdfComponentes.filaCampos(<(String, String)>[
          ('HORA ENTRADA', p.horaEntrada),
          ('HORA SALIDA', p.horaSalida),
          ('KM ENTRADA', p.kmEntrada),
          ('KM SALIDA', p.kmSalida),
        ]),
        PdfComponentes.filaCampos(<(String, String)>[
          ('KM RECORRIDOS', p.kmRecorridos),
          ('GASÓLEO LITROS', p.gasoleoLitros),
          ('IMPORTE', p.importe),
          ('E. SERVICIOS', p.numServicios),
        ]),
      ],
    );
  }

  static pw.Widget _revisado(bool revisado) {
    return pw.Row(
      children: <pw.Widget>[
        PdfComponentes.casilla(marcada: revisado),
        pw.SizedBox(width: 6),
        pw.Text(
          'REVISADO CONTROLES DE MANTENIMIENTO Y SEGURIDAD',
          style: PdfEstilos.etiqueta.copyWith(color: PdfEstilos.exito, letterSpacing: 0.3),
        ),
      ],
    );
  }

  static pw.Widget _tabla(List<ServicioParte> servicios) {
    return PdfComponentes.marco(
      pw.Column(
        children: <pw.Widget>[
          PdfComponentes.cabeceraTabla(_columnas),
          for (int i = 0; i < filasPorHoja; i++)
            PdfComponentes.filaTabla(
              columnas: _columnas,
              celdas: _celdas(i < servicios.length ? servicios[i] : null),
              indice: i,
              alto: _altoFila,
            ),
        ],
      ),
    );
  }

  static List<pw.Widget> _celdas(ServicioParte? s) {
    if (s == null) {
      return List<pw.Widget>.generate(_columnas.length, (_) => pw.SizedBox());
    }
    pw.Widget texto(String t, {pw.TextAlign align = pw.TextAlign.left}) =>
        pw.Text(t, style: PdfEstilos.celda, maxLines: 2, textAlign: align);
    return <pw.Widget>[
      texto(s.paciente),
      texto(s.domicilio),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Flexible(child: texto(s.origen)),
          pw.SizedBox(width: 6),
          pw.Flexible(child: texto(s.destino, align: pw.TextAlign.right)),
        ],
      ),
      for (final String h in <String>[s.horaRecibido, s.horaEnOrigen, s.horaABordo, s.horaEnDestino, s.horaFin])
        texto(h, align: pw.TextAlign.center),
    ];
  }
}
