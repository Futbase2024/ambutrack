import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Cabecera fija de "Pedir material": atrás, título, vehículo, mis solicitudes, buscador y pestañas
///
/// Sin [onBuscar] no se muestran buscador ni pestañas (estados de espera o sin vehículo).
class PedidoCabecera extends StatelessWidget {
  const PedidoCabecera({super.key, this.matricula, this.onBuscar, this.onSolicitudes});

  final String? matricula;
  final ValueChanged<String>? onBuscar;
  final VoidCallback? onSolicitudes;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<String>? buscar = onBuscar;
    final String? m = matricula;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                    tooltip: 'Volver',
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Pedir material', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
                        if (m != null)
                          Text(
                            'Ambulancia $m',
                            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                          ),
                      ],
                    ),
                  ),
                  if (onSolicitudes != null)
                    IconButton(
                      onPressed: onSolicitudes,
                      icon: const Icon(Icons.assignment_outlined, color: AppColors.primary),
                      tooltip: 'Mis solicitudes',
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    ),
                ],
              ),
              if (buscar != null) ...<Widget>[
                const SizedBox(height: 8),
                Padding(padding: const EdgeInsets.only(left: 8), child: PedidoBuscador(onChanged: buscar)),
                const TabBar(
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.onSurfaceMuted,
                  indicatorColor: AppColors.primary,
                  tabs: <Widget>[Tab(text: 'Del vehículo'), Tab(text: 'Catálogo')],
                ),
              ] else
                const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// Campo de búsqueda por nombre de material
class PedidoBuscador extends StatelessWidget {
  const PedidoBuscador({super.key, required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const OutlineInputBorder borde = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
      borderSide: BorderSide(color: AppColors.outline),
    );
    return TextField(
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w400),
      decoration: InputDecoration(
        hintText: 'Buscar material...',
        hintStyle: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted, fontWeight: FontWeight.w400),
        prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.onSurfaceMuted),
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: borde,
        enabledBorder: borde,
        focusedBorder: borde.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 2)),
      ),
    );
  }
}
