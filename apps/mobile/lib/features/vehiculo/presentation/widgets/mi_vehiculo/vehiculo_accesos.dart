import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Lista agrupada de accesos de gestión del vehículo
class VehiculoAccesos extends StatelessWidget {
  const VehiculoAccesos({super.key});

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      radio: 16,
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          _AccesoFila(
            icono: Icons.fact_check_outlined,
            color: AppColors.secondary,
            fondo: AppColors.secondarySoft,
            titulo: 'Checklist',
            onTap: () => context.push('/checklist-ambulancia'),
          ),
          const _Separador(),
          _AccesoFila(
            icono: Icons.history_rounded,
            color: AppColors.primary,
            fondo: AppColors.primarySoft,
            titulo: 'Historial',
            onTap: () => context.push('/vehiculo/historial'),
          ),
          const _Separador(),
          _AccesoFila(
            icono: Icons.medical_services_outlined,
            color: AppColors.info,
            fondo: AppColors.info.withValues(alpha: 0.15),
            titulo: 'Equipamiento',
            onTap: () => context.push('/vehiculo/equipamiento'),
          ),
          const _Separador(),
          _AccesoFila(
            icono: Icons.event_available_outlined,
            color: AppColors.warning,
            fondo: AppColors.warning.withValues(alpha: 0.15),
            titulo: 'Caducidades',
            onTap: () => context.push('/vehiculo/caducidades'),
          ),
          const _Separador(),
          _AccesoFila(
            icono: Icons.add_shopping_cart_outlined,
            color: AppColors.primary,
            fondo: AppColors.primarySoft,
            titulo: 'Pedir material',
            onTap: () => context.push('/vehiculo/pedir-material'),
          ),
          const _Separador(),
          _AccesoFila(
            icono: Icons.propane_tank_outlined,
            color: AppColors.info,
            fondo: AppColors.info.withValues(alpha: 0.15),
            titulo: 'Oxígeno',
            onTap: () => context.push('/vehiculo/oxigeno'),
          ),
          const _Separador(),
          _AccesoFila(
            icono: Icons.assignment_outlined,
            color: AppColors.secondary,
            fondo: AppColors.secondarySoft,
            titulo: 'Mis solicitudes',
            onTap: () => context.push('/vehiculo/solicitudes'),
          ),
          const _Separador(),
          _AccesoFila(
            icono: Icons.report_problem_outlined,
            color: AppColors.emergency,
            fondo: AppColors.error.withValues(alpha: 0.15),
            titulo: 'Reportar avería',
            destructiva: true,
            onTap: () => context.push('/vehiculo/reportar-incidencia'),
          ),
        ],
      ),
    );
  }
}

/// Fila de 56px con icono en caja de color, título y chevron
class _AccesoFila extends StatelessWidget {
  const _AccesoFila({
    required this.icono,
    required this.color,
    required this.fondo,
    required this.titulo,
    required this.onTap,
    this.destructiva = false,
  });

  final IconData icono;
  final Color color;
  final Color fondo;
  final String titulo;
  final VoidCallback onTap;
  final bool destructiva;

  @override
  Widget build(BuildContext context) {
    final Color colorTexto = destructiva ? AppColors.emergency : AppColors.onSurface;
    return InkWell(
      onTap: onTap,
      highlightColor: destructiva ? AppColors.error.withValues(alpha: 0.1) : AppColors.surfaceSubtle,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(10)),
                child: Icon(icono, size: 22, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(titulo, style: AppTextStyles.subtitle.copyWith(color: colorTexto)),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: destructiva ? AppColors.emergency : AppColors.onSurfaceMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Divisor entre filas
class _Separador extends StatelessWidget {
  const _Separador();

  @override
  Widget build(BuildContext context) => const Divider(height: 1, thickness: 1, color: AppColors.outline);
}
