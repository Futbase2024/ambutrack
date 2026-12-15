import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/rol_label.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../widgets/perfil_cabecera.dart';
import '../widgets/perfil_secciones.dart';

/// Perfil del trabajador (raíz de la pestaña Perfil, rediseño Stitch)
class PerfilPage extends StatelessWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (BuildContext context, AuthState state) {
          if (state is AuthLoading) {
            return const SafeArea(child: Center(child: CircularProgressIndicator()));
          }
          if (state is! AuthAuthenticated) {
            return const SafeArea(
              child: AppEmptyState(icon: Icons.person_off_outlined, title: 'No has iniciado sesión'),
            );
          }
          return _PerfilContenido(auth: state);
        },
      ),
    );
  }
}

class _PerfilContenido extends StatelessWidget {
  const _PerfilContenido({required this.auth});

  final AuthAuthenticated auth;

  String get _nombre {
    final TPersonalEntity? p = auth.personal;
    final String desdePersonal = p == null ? '' : '${p.nombre} ${p.apellidos}'.trim();
    if (desdePersonal.isNotEmpty) {
      return desdePersonal;
    }
    return auth.user.nombreCompleto ?? auth.user.email;
  }

  String? get _puesto {
    final String? categoria = auth.personal?.categoria?.trim();
    if (categoria != null && categoria.isNotEmpty) {
      return categoria;
    }
    return rolLabel(auth.user.rol);
  }

  String? get _telefono {
    final TPersonalEntity? p = auth.personal;
    final String? movil = p?.movil;
    return (movil != null && movil.trim().isNotEmpty) ? movil : p?.telefono;
  }

  @override
  Widget build(BuildContext context) {
    final TPersonalEntity? personal = auth.personal;
    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        PerfilCabecera(
          nombre: _nombre,
          puesto: _puesto,
          empresaId: personal?.empresaId,
          avatarUrl: auth.user.avatarUrl,
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                PerfilDatosPersonales(
                  dni: personal?.dni,
                  telefono: _telefono,
                  email: personal?.email ?? auth.user.email,
                ),
                const SizedBox(height: 16),
                const PerfilCuentaPreferencias(),
                const SizedBox(height: 20),
                const PerfilCerrarSesion(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
