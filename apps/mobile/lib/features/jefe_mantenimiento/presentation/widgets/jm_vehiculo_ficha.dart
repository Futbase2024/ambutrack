import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

/// Datos generales: tipo, kilometraje, ubicación y último checklist
class JmVehiculoDatos extends StatelessWidget {
  const JmVehiculoDatos({super.key, required this.vehiculo, this.checklist});

  final VehiculoEntity vehiculo;
  final ChecklistVehiculoEntity? checklist;

  @override
  Widget build(BuildContext context) {
    final double? km = vehiculo.kmActual;
    final int? kmProximo = vehiculo.kmProximoMantenimiento;
    final NumberFormat n = NumberFormat.decimalPattern('es');
    final ChecklistVehiculoEntity? c = checklist;
    return JefaturaSeccion(
      titulo: 'Datos',
      icono: Icons.airport_shuttle_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          JefaturaDato(etiqueta: 'Tipo', valor: vehiculo.tipoVehiculo),
          JefaturaDato(etiqueta: 'Marca y modelo', valor: '${vehiculo.marca} ${vehiculo.modelo}'.trim()),
          if (km != null) JefaturaDato(etiqueta: 'Kilometraje', valor: '${n.format(km.round())} km'),
          if (kmProximo != null) JefaturaDato(etiqueta: 'Próx. revisión', valor: '${n.format(kmProximo)} km'),
          if ((vehiculo.ubicacionActual ?? '').isNotEmpty)
            JefaturaDato(etiqueta: 'Ubicación', valor: vehiculo.ubicacionActual!),
          JefaturaDato(
            etiqueta: 'Último checklist',
            valor: c == null
                ? 'Sin checklists'
                : '${fechaCorta(c.fechaRealizacion)} · ${c.realizadoPorNombre.toUpperCase()}',
          ),
        ],
      ),
    );
  }
}

/// ITV, seguro, homologación y documentos de la dotación con su estado
class JmDocumentacionSeccion extends StatelessWidget {
  const JmDocumentacionSeccion({super.key, required this.vehiculo, required this.dotacion});

  final VehiculoEntity vehiculo;
  final List<StockVehiculoEntity> dotacion;

  @override
  Widget build(BuildContext context) {
    final List<StockVehiculoEntity> documentos = dotacion
        .where((StockVehiculoEntity l) => l.esDocumento && !l.excluido && l.fechaCaducidad != null)
        .toList();
    return JefaturaSeccion(
      titulo: 'ITV y documentación',
      icono: Icons.description_outlined,
      child: Column(
        children: <Widget>[
          _FilaVencimiento(nombre: 'ITV periódica', fecha: vehiculo.proximaItv),
          _FilaVencimiento(nombre: 'Seguro obligatorio', fecha: vehiculo.fechaVencimientoSeguro),
          _FilaVencimiento(nombre: 'Homologación sanitaria', fecha: vehiculo.fechaVencimientoHomologacion),
          _FilaVencimiento(nombre: 'Caducidad del vehículo', fecha: vehiculo.fechaCaducidad),
          for (final StockVehiculoEntity d in documentos)
            _FilaVencimiento(nombre: d.productoNombre ?? 'Documento', fecha: d.fechaCaducidad),
        ],
      ),
    );
  }
}

class _FilaVencimiento extends StatelessWidget {
  const _FilaVencimiento({required this.nombre, required this.fecha});

  final String nombre;
  final DateTime? fecha;

  @override
  Widget build(BuildContext context) {
    final DateTime? f = fecha?.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(nombre, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
                Text(
                  f == null ? 'Sin fecha registrada' : 'Válida hasta ${_fecha.format(f)}',
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          if (f != null) IntrinsicWidth(child: AppBadgeEstado(estilo: estiloVencimiento(f))),
        ],
      ),
    );
  }
}
