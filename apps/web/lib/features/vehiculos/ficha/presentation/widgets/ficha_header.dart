import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/core/widgets/vehiculos/matricula_placa.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_gestion_columns.dart';
import 'package:material_ui/material_ui.dart';

/// Cabecera de la ficha: ilustración, matrícula, estado, descripción y acciones
class FichaHeader extends StatelessWidget {
  const FichaHeader({
    required this.vehiculo,
    required this.onTaller,
    required this.onQr,
    this.onEditar,
    super.key,
  });

  final VehiculoEntity vehiculo;
  final VoidCallback onTaller;
  /// null si el usuario no puede editar vehículos (botón oculto)
  final VoidCallback? onEditar;
  final VoidCallback onQr;

  String get _descripcion {
    final VehiculoEntity v = vehiculo;
    final List<String> partes = <String>[
      '${v.marca} ${v.modelo}'.trim(),
      <String>[v.tipoVehiculo, if (v.categoria.trim().isNotEmpty) '(${v.categoria})'].join(' ').trim(),
      if (v.ubicacionActual != null && v.ubicacionActual!.trim().isNotEmpty) v.ubicacionActual!.trim(),
    ]..removeWhere((String s) => s.isEmpty);
    return partes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final VehiculoEntity v = vehiculo;
    final String? alias = v.alias?.trim().isNotEmpty == true ? v.alias!.trim() : v.numeroInterno;
    return Wrap(
      spacing: 24,
      runSpacing: 16,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const _Ilustracion(),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    MatriculaPlaca(matricula: v.matricula),
                    if (alias != null && alias.isNotEmpty) ...<Widget>[
                      const SizedBox(width: 10),
                      Text(alias, style: AppTypography.bodyMedium.copyWith(color: AppColors.onSurfaceMuted)),
                    ],
                    const SizedBox(width: 12),
                    FichaEstadoPill(text: vehiculoEstadoLabel(v.estado), color: vehiculoEstadoColor(v.estado)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(_descripcion, style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted)),
              ],
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IconButton(
              tooltip: 'Imprimir QR',
              onPressed: onQr,
              icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.onSurfaceMuted),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: onTaller,
              icon: const Icon(Icons.build_outlined, size: 18),
              label: const Text('Abrir parte de taller'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.onSurface,
                side: const BorderSide(color: AppColors.outlineStrong),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            if (onEditar != null) ...<Widget>[
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: onEditar,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar vehículo'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Ilustración de ambulancia (la del login, recortada al vehículo)
class _Ilustracion extends StatelessWidget {
  const _Ilustracion();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 168,
      height: 96,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: FittedBox(
        fit: BoxFit.cover,
        child: ClipRect(
          child: Align(
            // Recorte del área de la ambulancia dentro de la ilustración completa
            alignment: const Alignment(-0.85, 0.4),
            widthFactor: 0.56,
            heightFactor: 0.42,
            child: Image.asset('lib/core/assets/ambulancia_login.png'),
          ),
        ),
      ),
    );
  }
}
