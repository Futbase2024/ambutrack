import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_event.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_gestion_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Página del catálogo y stock de repuestos del taller
class RepuestosTallerPage extends StatelessWidget {
  const RepuestosTallerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocProvider<RepuestoTallerBloc>(
        create: (BuildContext _) => getIt<RepuestoTallerBloc>()..add(const RepuestoTallerLoadRequested()),
        child: const Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: RepuestoTallerGestionView(),
        ),
      ),
    );
  }
}
