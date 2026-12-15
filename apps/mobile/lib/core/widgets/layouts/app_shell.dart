import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../features/auth/presentation/utils/perfil_oficina.dart';
import '../../../features/registro_horario/presentation/bloc/registro_horario_bloc.dart';
import '../../../features/registro_horario/presentation/bloc/registro_horario_state.dart';
import '../../../features/registro_horario/presentation/utils/turno_activo.dart';
import '../../theme/app_colors.dart';
import 'app_bottom_nav.dart';

/// Contenedor de las pestañas principales con la barra inferior
///
/// Servicios, Vehículo y Trámites requieren el turno iniciado: sin turno se
/// muestran atenuadas y al pulsarlas se explica por qué no se puede entrar.
///
/// Perfil de oficina (jefaturas, administración, coordinación sin ambulancia):
/// se ocultan Servicios y Vehículo, que solo tienen sentido con vehículo asignado.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<AppBottomNavItem> _items = <AppBottomNavItem>[
    AppBottomNavItem(icon: Icons.home_outlined, iconActivo: Icons.home_rounded, etiqueta: 'Inicio'),
    AppBottomNavItem(
      icon: Icons.local_hospital_outlined,
      iconActivo: Icons.local_hospital_rounded,
      etiqueta: 'Servicios',
      requiereTurno: true,
    ),
    AppBottomNavItem(
      icon: Icons.airport_shuttle_outlined,
      iconActivo: Icons.airport_shuttle_rounded,
      etiqueta: 'Vehículo',
      requiereTurno: true,
    ),
    AppBottomNavItem(
      icon: Icons.description_outlined,
      iconActivo: Icons.description_rounded,
      etiqueta: 'Trámites',
      requiereTurno: true,
    ),
    AppBottomNavItem(icon: Icons.person_outline_rounded, iconActivo: Icons.person_rounded, etiqueta: 'Perfil'),
  ];

  /// Ramas visibles para perfil de oficina: Inicio, Trámites y Perfil
  static const List<int> _ramasOficina = <int>[0, 3, 4];

  static final List<int> _todasLasRamas = List<int>.generate(_items.length, (int i) => i);

  void _seleccionar(BuildContext context, int indice, {required bool turnoActivo}) {
    final AppBottomNavItem item = _items[indice];
    if (item.requiereTurno && !turnoActivo && indice != navigationShell.currentIndex) {
      debugPrint('🧭 [AppShell] ${item.etiqueta} bloqueada: sin turno iniciado');
      avisarRequiereTurno(context, item.etiqueta);
      return;
    }
    // Pulsar la pestaña activa vuelve a su raíz
    navigationShell.goBranch(indice, initialLocation: indice == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: navigationShell,
      bottomNavigationBar: BlocBuilder<RegistroHorarioBloc, RegistroHorarioState>(
        // Solo estados con el turno conocido: evita parpadeos al fichar o recargar
        buildWhen: (RegistroHorarioState _, RegistroHorarioState actual) => turnoActivoDe(actual) != null,
        builder: (BuildContext context, RegistroHorarioState state) {
          // Mientras no se conozca el turno no se bloquea nada
          final bool turnoActivo = turnoActivoDe(state) ?? true;
          final List<int> ramas = esPerfilOficina(context.watch<AuthBloc>().state) ? _ramasOficina : _todasLasRamas;
          final int actual = ramas.indexOf(navigationShell.currentIndex);
          return AppBottomNav(
            items: <AppBottomNavItem>[for (final int r in ramas) _items[r]],
            indiceActual: actual < 0 ? 0 : actual,
            turnoActivo: turnoActivo,
            onSeleccionar: (int i) => _seleccionar(context, ramas[i], turnoActivo: turnoActivo),
          );
        },
      ),
    );
  }
}
