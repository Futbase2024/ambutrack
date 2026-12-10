import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/form/almacen_cantidad_stepper.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Campos del formulario de transferencia de stock
class StockTransferenciaFormBody extends StatelessWidget {
  const StockTransferenciaFormBody({
    super.key,
    required this.stock,
    required this.producto,
    required this.cantidad,
    required this.onCantidad,
    required this.vehiculos,
    required this.vehiculo,
    required this.onVehiculo,
    required this.motivo,
    this.motivoFefo,
  });

  final StockEntity stock;
  final ProductoEntity? producto;
  final int cantidad;
  final ValueChanged<int> onCantidad;
  final List<String> vehiculos;
  final String? vehiculo;
  final ValueChanged<String?> onVehiculo;
  final TextEditingController motivo;

  /// Solo si el lote no es el que antes caduca (FEFO): motivo obligatorio para usarlo
  final TextEditingController? motivoFefo;

  @override
  Widget build(BuildContext context) {
    final ProductoEntity? p = producto;
    final String unidad = p?.unidadMedida ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GestionFormSection(title: 'Origen', first: true),
        if (p != null) ...<Widget>[
          GestionFormRow(label: 'Producto', child: GestionFormReadOnly(value: p.nombre)),
          GestionFormRow(label: 'Categoría', child: GestionFormReadOnly(value: p.categoria?.label ?? '-')),
        ],
        GestionFormRow(
          label: 'Disponible',
          child: GestionFormReadOnly(value: '${stock.cantidadActual} $unidad'.trim()),
        ),
        if (stock.ubicacionFisica != null)
          GestionFormRow(label: 'Ubicación', child: GestionFormReadOnly(value: stock.ubicacionFisica!)),
        GestionFormRow(label: 'Lote', child: GestionFormReadOnly(value: stock.lote ?? 'Sin lote')),
        GestionFormRow(
          label: 'Caducidad',
          child: GestionFormReadOnly(
            value: stock.fechaCaducidad == null ? 'Sin caducidad' : DateFormat('dd/MM/yyyy').format(stock.fechaCaducidad!),
          ),
        ),
        const GestionFormSection(title: 'Transferencia'),
        GestionFormRow(
          label: 'Cantidad',
          required: true,
          child: AlmacenCantidadStepper(
            value: cantidad.toDouble(),
            min: 1,
            max: stock.cantidadActual.toDouble(),
            unit: p != null ? unidad : null,
            onChanged: (double v) => onCantidad(v.toInt()),
          ),
        ),
        GestionFormRow(
          label: 'Vehículo',
          required: true,
          child: GestionSearchField<String>(
            value: vehiculo,
            required: true,
            hint: 'Selecciona el vehículo',
            options: vehiculos.map((String v) => GestionOption<String>(v, v)).toList(growable: false),
            onChanged: onVehiculo,
          ),
        ),
        const _AvisoLote(),
        if (motivoFefo != null)
          GestionFormRow(
            label: 'Fuera de FEFO',
            required: true,
            multiline: true,
            child: GestionTextField(
              controller: motivoFefo!,
              hint: 'Hay otro lote que caduca antes: indica por qué usas este',
              maxLines: 2,
              validator: (String? v) => (v == null || v.trim().isEmpty) ? 'Indica el motivo' : null,
            ),
          ),
        GestionFormRow(
          label: 'Motivo',
          required: true,
          multiline: true,
          child: GestionTextField(
            controller: motivo,
            hint: 'Motivo de la transferencia',
            maxLines: 3,
            validator: (String? v) => (v == null || v.trim().isEmpty) ? 'El motivo es obligatorio' : null,
          ),
        ),
      ],
    );
  }
}

/// Explica adónde va el lote dentro del vehículo
class _AvisoLote extends StatelessWidget {
  const _AvisoLote();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline, size: 18, color: AppColors.info),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'El lote y su caducidad pasan al vehículo como un lote más de su línea de dotación: '
              'si ya tiene ese lote, se suma; si no, se añade sin mezclar caducidades.',
              style: TextStyle(fontSize: 12, color: AppColors.gray700, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
