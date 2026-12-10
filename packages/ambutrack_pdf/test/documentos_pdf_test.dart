import 'dart:io';
import 'dart:typed_data';

import 'package:ambutrack_pdf/ambutrack_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

/// Maqueta los documentos completos: cualquier error de layout del motor PDF
/// (alturas infinitas, desbordes...) hace fallar el test.
///
/// Con `PDF_SALIDA=/ruta/dir` se guardan los PDF para revisarlos a ojo.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const EmpresaParte empresa = EmpresaParte(
    nombre: 'Ambulancias Barbate',
    razonSocial: 'Ambulancias Barbate S.C.A.',
    direccion: 'Calle del Choco, 5',
    telefono: '956475343',
    cif: 'B12345678',
  );

  const ServicioParte servicio = ServicioParte(
    paciente: 'ANDRES NUÑEZ PECCI',
    domicilio: 'C/ AS DE GUIA, 21',
    origen: 'IDA · DOMICILIO',
    destino: 'H. PTO. REAL',
    entidad: 'SAS',
    horaRecibido: '07:58',
    horaEnOrigen: '08:11',
    horaABordo: '08:20',
    horaEnDestino: '09:30',
    horaFin: '09:44',
  );

  final ParteDiarioData parte = ParteDiarioData(
    empresa: empresa,
    tecnico: 'MARÍA GARCÍA LÓPEZ',
    fecha: '09/12/2026',
    matricula: '0538MYC',
    horaEntrada: '07:25',
    kmEntrada: '150001',
    numServicios: '20',
    revisadoControles: true,
    // 20 servicios: fuerza una segunda hoja de servicios
    servicios: List<ServicioParte>.filled(20, servicio),
    incidencias: const <String>['No tiene teléfono y no se le puede localizar'],
    checklist: const <ChecklistParte>[
      ChecklistParte(nombre: 'NIVEL DE ACEITE', correcto: true),
      ChecklistParte(nombre: 'LUCES', correcto: false, observacion: 'Piloto trasero fundido'),
    ],
    combustible: '3/4',
    declaracionAptitud: true,
  );

  Future<void> guardar(String nombre, Uint8List bytes) async {
    final String? dir = Platform.environment['PDF_SALIDA'];
    if (dir != null) await File('$dir/$nombre.pdf').writeAsBytes(bytes);
  }

  test('parte diario: hojas de servicios + revisión del vehículo', () async {
    final Uint8List bytes = await ParteDiarioPdf.generar(<ParteDiarioData>[parte]);
    expect(bytes, isNotEmpty);
    await guardar('parte_diario', bytes);
  });

  test('parte diario sin servicios ni revisión', () async {
    final Uint8List bytes = await ParteDiarioPdf.generar(<ParteDiarioData>[
      const ParteDiarioData(empresa: EmpresaParte(nombre: 'Empresa'), tecnico: 'X', fecha: '09/12/2026'),
    ]);
    expect(bytes, isNotEmpty);
  });

  test('registro de jornada', () async {
    final Uint8List bytes = await RegistroJornadaPdf.generar(<RegistroJornadaData>[
      const RegistroJornadaData(
        empresa: empresa,
        trabajador: 'MARÍA GARCÍA LÓPEZ',
        periodo: 'DICIEMBRE 2026',
        totalHoras: '8:00',
        filas: <FilaRegistroJornada>[
          FilaRegistroJornada(dia: 'Lun 01', entrada: '07:00', salida: '15:00', horas: '8:00'),
          FilaRegistroJornada(dia: 'Sáb 06', entrada: '', salida: '', horas: '', festivo: true),
        ],
      ),
    ]);
    expect(bytes, isNotEmpty);
    await guardar('registro_jornada', bytes);
  });
}
