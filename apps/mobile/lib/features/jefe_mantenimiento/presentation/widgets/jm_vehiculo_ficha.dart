import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import 'jm_comunes.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

/// "Hoy 06:50", "Ayer 19:40" o "6 dic 07:15"
String fechaCorta(DateTime f) {
  final DateTime l = f.toLocal();
  final DateTime hoy = DateTime.now();
  final DateTime dia = DateTime(l.year, l.month, l.day);
  final int dias = DateTime(hoy.year, hoy.month, hoy.day).difference(dia).inDays;
  final String hora = DateFormat('HH:mm').format(l);
  return switch (dias) {
    0 => 'Hoy $hora',
    1 => 'Ayer $hora',
    _ => '${DateFormat('d MMM', 'es').format(l)} $hora',
  };
}

/// Badge según los días que faltan para una fecha de vencimiento
AppBadgeEstilo estiloVencimiento(DateTime fecha) {
  final DateTime hoy = DateTime.now();
  final int dias = DateTime(
    fecha.year,
    fecha.month,
    fecha.day,
  ).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
  if (dias < 0) {
    return AppBadgeEstilo.error('Vencida');
  }
  if (dias <= 30) {
    return AppBadgeEstilo.aviso(dias == 0 ? 'Hoy' : 'En $dias días');
  }
  return AppBadgeEstilo.ok('Al día');
}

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
    return JmSeccion(
      titulo: 'Datos',
      icono: Icons.airport_shuttle_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          JmDato(etiqueta: 'Tipo', valor: vehiculo.tipoVehiculo),
          JmDato(etiqueta: 'Marca y modelo', valor: '${vehiculo.marca} ${vehiculo.modelo}'.trim()),
          if (km != null) JmDato(etiqueta: 'Kilometraje', valor: '${n.format(km.round())} km'),
          if (kmProximo != null) JmDato(etiqueta: 'Próx. revisión', valor: '${n.format(kmProximo)} km'),
          if ((vehiculo.ubicacionActual ?? '').isNotEmpty)
            JmDato(etiqueta: 'Ubicación', valor: vehiculo.ubicacionActual!),
          JmDato(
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
    return JmSeccion(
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
