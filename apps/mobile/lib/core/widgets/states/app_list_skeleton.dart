import 'package:material_ui/material_ui.dart';

import '../../theme/app_sizes.dart';
import '../loading/app_skeleton.dart';

/// Skeleton de lista de tarjetas (sustituye al spinner centrado en listas)
class AppListSkeleton extends StatelessWidget {
  const AppListSkeleton({super.key, this.items = 4, this.itemHeight = 120});

  final int items;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items,
      separatorBuilder: (_, _) => const SizedBox(height: AppSizes.spacingMedium),
      itemBuilder: (_, _) => AppSkeleton(
        width: double.infinity,
        height: itemHeight,
        radius: AppSizes.radiusMedium,
      ),
    );
  }
}
