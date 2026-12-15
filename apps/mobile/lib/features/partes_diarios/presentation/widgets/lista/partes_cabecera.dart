import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Cabecera blanca con botón volver y título (lista y detalle de partes)
class PartesCabecera extends StatelessWidget {
  const PartesCabecera({super.key, required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Row(
            children: <Widget>[
              IconButton(
                tooltip: 'Volver',
                iconSize: 24,
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                color: AppColors.onSurface,
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => context.canPop() ? context.pop() : context.go('/'),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  titulo,
                  style: AppTextStyles.title.copyWith(height: 26 / 20, letterSpacing: -0.2, color: AppColors.onSurface),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
