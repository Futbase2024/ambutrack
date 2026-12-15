import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_entrada.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Importe destacado del total
class _CosteTotal extends StatelessWidget {
  const _CosteTotal({required this.importe});

  final double importe;

  @override
  Widget build(BuildContext context) {
    return Text(
      GestionFormatters.moneda(importe),
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary),
    );
  }
}

/// Ficha de un mantenimiento del historial
class HistorialMantenimientoTab extends StatelessWidget {
  const HistorialMantenimientoTab({required this.mantenimiento, required this.entrada, super.key});

  final MantenimientoEntity mantenimiento;
  final HistorialEntrada entrada;

  @override
  Widget build(BuildContext context) {
    final MantenimientoEntity m = mantenimiento;
    final int? dias = entrada.dias;
    return GestionDetailBody(
      children: <Widget>[
        const GestionDetailSection(title: 'Mantenimiento'),
        GestionDetailField(label: 'Vehículo', value: entrada.vehiculoMatricula),
        GestionDetailField(label: 'Tipo', value: m.tipoMantenimiento.displayName),
        GestionDetailField(label: 'Taller', value: m.taller),
        GestionDetailField(label: 'Mecánico', value: m.mecanicoResponsable),
        GestionDetailField(label: 'Nº orden', value: m.numeroOrden),
        GestionDetailField(label: 'Km', value: m.kmVehiculo.toStringAsFixed(0)),
        const GestionDetailSection(title: 'Fechas'),
        GestionDetailField(label: 'Fecha', value: GestionFormatters.fecha(m.fecha)),
        GestionDetailField(label: 'Inicio', value: GestionFormatters.fecha(m.fechaInicio)),
        GestionDetailField(label: 'Fin', value: GestionFormatters.fecha(m.fechaFin)),
        GestionDetailField(label: 'Duración', value: dias == null ? null : '$dias días'),
        GestionDetailField(label: 'Próxima fecha', value: GestionFormatters.fecha(m.proximaFechaSugerida)),
        GestionDetailField(label: 'Próximos km', value: m.proximoKmSugerido?.toString()),
        const GestionDetailSection(title: 'Costes'),
        GestionDetailField(label: 'Mano de obra', value: GestionFormatters.moneda(m.costoManoObra ?? 0)),
        GestionDetailField(label: 'Repuestos', value: GestionFormatters.moneda(m.costoRepuestos ?? 0)),
        GestionDetailField(
          label: 'Total',
          child: _CosteTotal(importe: m.costoTotal),
        ),
        const GestionDetailSection(title: 'Descripción'),
        TallerDetailText(m.descripcion),
        const GestionDetailSection(title: 'Trabajos realizados'),
        TallerDetailText(m.trabajosRealizados),
      ],
    );
  }
}

/// Ficha de una ITV / revisión del historial
class HistorialItvTab extends StatelessWidget {
  const HistorialItvTab({required this.itv, required this.entrada, super.key});

  final ItvRevisionEntity itv;
  final HistorialEntrada entrada;

  @override
  Widget build(BuildContext context) {
    final ItvRevisionEntity i = itv;
    return GestionDetailBody(
      children: <Widget>[
        const GestionDetailSection(title: 'Inspección'),
        GestionDetailField(label: 'Vehículo', value: entrada.vehiculoMatricula),
        GestionDetailField(label: 'Tipo', value: i.tipo.displayName),
        GestionDetailField(label: 'Resultado', value: i.resultado.displayName),
        GestionDetailField(label: 'Estación / taller', value: i.taller),
        GestionDetailField(label: 'Nº documento', value: i.numeroDocumento),
        GestionDetailField(label: 'Km', value: i.kmVehiculo.toStringAsFixed(0)),
        const GestionDetailSection(title: 'Fechas'),
        GestionDetailField(label: 'Fecha', value: GestionFormatters.fecha(i.fecha)),
        GestionDetailField(label: 'Vencimiento', value: GestionFormatters.fecha(i.fechaVencimiento)),
        const GestionDetailSection(title: 'Coste'),
        GestionDetailField(
          label: 'Total',
          child: _CosteTotal(importe: i.costoTotal),
        ),
        const GestionDetailSection(title: 'Observaciones'),
        TallerDetailText(i.observaciones),
      ],
    );
  }
}
