import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion_frame/gestion_frame.dart';
import 'package:ambutrack_web/features/administracion/configuracion/presentation/cubit/parametros_empresa_cubit.dart';
import 'package:ambutrack_web/features/administracion/configuracion/presentation/widgets/configuracion_content.dart';
import 'package:ambutrack_web/features/administracion/multicentro/domain/repositories/empresas_tenant_repository.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Configuración General: datos de la app, el entorno y la sesión (solo lectura) y los parámetros de la
/// empresa (`empresas.configuracion.parametros`), que solo puede cambiar administración.
class ConfiguracionGeneralPage extends StatelessWidget {
  const ConfiguracionGeneralPage({this.title = 'Configuración General', super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: GestionFrame(
          toolbar: GestionToolbar(
            title: title,
            icon: Icons.settings,
            groups: const <List<GestionToolbarAction>>[],
            trailing: const GestionToolbarBadge(
              label: 'Parámetros: solo administración',
              color: AppColors.gray600,
              icon: Icons.admin_panel_settings_outlined,
            ),
          ),
          contentPadding: EdgeInsets.zero,
          content: BlocProvider<ParametrosEmpresaCubit>(
            create: (_) => ParametrosEmpresaCubit(getIt<EmpresasTenantRepository>())..cargar(),
            child: BlocBuilder<AuthBloc, AuthState>(
              builder: (BuildContext context, AuthState state) => ConfiguracionContent(
                user: state is AuthAuthenticated ? state.user : null,
              ),
            ),
          ),
          statusBar: const GestionStatusBar(
            items: <String>[
              'Datos de la aplicación y la sesión: solo lectura',
              'Parámetros guardados por empresa (empresas.configuracion)',
            ],
          ),
        ),
      ),
    );
  }
}
