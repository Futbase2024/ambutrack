import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_pdf/ambutrack_pdf.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/widgets/empresa_documentos/empresa_logo_picker.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;

/// Genera un parte diario de ejemplo para comprobar cómo queda la cabecera
abstract final class ParteVistaPrevia {
  static Future<void> abrir({required EmpresaTenantEntity empresa, LogoSeleccionado? logoNuevo}) async {
    final pw.ImageProvider? logo =
        logoNuevo != null ? pw.MemoryImage(logoNuevo.bytes) : await ParteDiarioPdf.cargarLogo(empresa.logoUrl);
    final ParteDiarioData parte = ParteDiarioData(
      empresa: EmpresaParte(
        nombre: empresa.nombre,
        razonSocial: empresa.razonSocial,
        direccion: empresa.direccion,
        telefono: empresa.telefono,
        cif: empresa.cif,
        logo: logo,
      ),
      tecnico: 'TÉCNICO DE EJEMPLO',
      companero: 'COMPAÑERO DE EJEMPLO',
      matricula: '0000XXX',
      fecha: DateFormat('dd/MM/yyyy').format(DateTime.now()),
      horaEntrada: '08:00',
      horaSalida: '16:00',
      numServicios: '1',
      revisadoControles: true,
      servicios: const <ServicioParte>[
        ServicioParte(
          paciente: 'PACIENTE DE EJEMPLO',
          domicilio: 'CALLE EJEMPLO, 1',
          origen: 'DOMICILIO',
          destino: 'HOSPITAL',
          entidad: 'SAS',
          horaRecibido: '08:40',
          horaEnOrigen: '09:00',
          horaABordo: '09:10',
          horaEnDestino: '10:05',
          horaFin: '10:15',
        ),
      ],
    );
    await ParteDiarioPdf.imprimir(<ParteDiarioData>[parte], nombreArchivo: 'vista_previa_parte');
  }
}
