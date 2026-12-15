import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_flota_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_gestion_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Página de ITS (Inspección Técnico-Sanitaria) de la flota
class ItsPage extends StatelessWidget {
  const ItsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocProvider<ItsFlotaCubit>(
        create: (BuildContext _) => getIt<ItsFlotaCubit>()..cargar(),
        child: const Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: ItsGestionView(),
        ),
      ),
    );
  }
}
