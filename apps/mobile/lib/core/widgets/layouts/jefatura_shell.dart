import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../features/home_android/presentation/models/home_datos_turno.dart';
import '../../../features/registro_horario/presentation/bloc/registro_horario_bloc.dart';
import '../../../features/registro_horario/presentation/bloc/registro_horario_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'app_bottom_nav.dart';

/// Contenedor de las pestañas de un modo de jefatura (multirol)
///
/// Ninguna pestaña requiere turno. Si el usuario está fichado (p. ej. TES que
/// además es jefe), una banda verde lo recuerda y lleva a "Mi turno".
class JefaturaShell extends StatelessWidget {
  const JefaturaShell({super.key, required this.navigationShell, required this.items});

  final StatefulNavigationShell navigationShell;
  final List<AppBottomNavItem> items;

  void _seleccionar(int indice) {
    // Pulsar la pestaña activa vuelve a su raíz
    navigationShell.goBranch(indice, initialLocation: indice == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: BlocBuilder<RegistroHorarioBloc, RegistroHorarioState>(
        builder: (BuildContext context, RegistroHorarioState state) {
          final HomeDatosTurno turno = HomeDatosTurno.desde(state);
          if (!turno.activo) {
            return navigationShell;
          }
          return Column(
            children: <Widget>[
              _BandaEnServicio(matricula: turno.matricula),
              // La banda ya ocupa la zona segura superior: las cabeceras no deben repetirla
              Expanded(
                child: MediaQuery.removePadding(context: context, removeTop: true, child: navigationShell),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: AppBottomNav(
        items: items,
        indiceActual: navigationShell.currentIndex,
        turnoActivo: true,
        onSeleccionar: _seleccionar,
      ),
    );
  }
}

/// Banda "En servicio · matrícula": visible en jefatura mientras el turno está abierto
class _BandaEnServicio extends StatelessWidget {
  const _BandaEnServicio({required this.matricula});

  final String? matricula;

  @override
  Widget build(BuildContext context) {
    final String? m = matricula;
    final String texto = (m != null && m.isNotEmpty) ? 'En servicio · $m' : 'En servicio';
    return Material(
      color: AppColors.success,
      child: SafeArea(
        bottom: false,
        child: InkWell(
          onTap: () => context.go('/'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.radio_button_checked_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      texto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    'Ir a Mi turno',
                    style: AppTextStyles.caption.copyWith(color: Colors.white, decoration: TextDecoration.underline),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
