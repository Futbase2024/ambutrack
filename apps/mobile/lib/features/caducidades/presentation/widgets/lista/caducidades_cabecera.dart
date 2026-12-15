import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Cabecera fija de Caducidades: atrás, título, vehículo y buscador
///
/// Sin [onBuscar] no se muestra el buscador (p. ej. sin vehículo asignado).
/// Con [onSolicitudes] aparece el acceso a "Mis solicitudes" de reposición.
class CaducidadesCabecera extends StatelessWidget {
  const CaducidadesCabecera({super.key, this.matricula, this.onBuscar, this.onSolicitudes});

  final String? matricula;
  final ValueChanged<String>? onBuscar;
  final VoidCallback? onSolicitudes;

  @override
  Widget build(BuildContext context) {
    final String? m = matricula;
    final ValueChanged<String>? buscar = onBuscar;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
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
                  Expanded(child: _Titulo(matricula: m)),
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
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _Buscador(onChanged: buscar),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.matricula});

  final String? matricula;

  @override
  Widget build(BuildContext context) {
    final String? m = matricula;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Caducidades', style: AppTextStyles.title.copyWith(color: AppColors.onSurface, letterSpacing: -0.2)),
        if (m != null && m.isNotEmpty)
          Text(
            'Ambulancia $m',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.onSurfaceMuted,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}

/// Campo de búsqueda por material o lote
class _Buscador extends StatelessWidget {
  const _Buscador({required this.onChanged});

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
        hintText: 'Buscar material o lote...',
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
