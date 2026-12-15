import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/states/states.dart';

/// Estado vacío cuando no hay notificaciones
class NotificacionesEmptyState extends StatelessWidget {
  const NotificacionesEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppEmptyState(
      icon: Icons.notifications_none_rounded,
      title: 'No hay notificaciones',
      message: 'Cuando recibas nuevas notificaciones aparecerán aquí',
    );
  }
}
