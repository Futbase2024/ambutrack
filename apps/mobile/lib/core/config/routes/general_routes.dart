import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/presentation/pages/login_page.dart';
import '../../../features/home_android/presentation/pages/home_android_page.dart';
import '../../../features/notificaciones/presentation/pages/notificaciones_page.dart';
import '../../../features/partes_diarios/presentation/pages/partes_diarios_page.dart';
import '../../../features/perfil/presentation/pages/perfil_page.dart';
import '../../../features/registro_horario/presentation/pages/registro_horario_page.dart';
import '../../../features/vestuario/presentation/pages/vestuario_page.dart';
import '../../widgets/layouts/main_layout.dart';
import 'route_transitions.dart';

/// Rutas generales de la app (sin subrutas)

/// Ruta pública - Login
GoRoute loginRoute() => animatedRoute(
      path: '/login',
      name: 'login',
      builder: (_) => const LoginPage(),
    );

/// Home Android (con MainLayout)
GoRoute homeRoute() => animatedRoute(
      path: '/',
      name: 'home',
      builder: (_) => const MainLayout(
        isHomePage: true,
        currentLocation: '/',
        child: HomeAndroidPage(),
      ),
    );

/// Registro de Horario (página independiente con su propio AppBar)
GoRoute registroHorarioRoute() => animatedRoute(
      path: '/registro-horario',
      name: 'registro-horario',
      builder: (_) => const RegistroHorarioPage(),
    );

/// Partes Diarios
GoRoute partesDiariosRoute() => animatedRoute(
      path: '/partes-diarios',
      name: 'partes-diarios',
      builder: (_) => const PartesDiariosPage(),
    );

/// Incidencias: se reportan desde "Mi vehículo"
GoRoute incidenciasRedirectRoute() => GoRoute(
      path: '/incidencias',
      name: 'incidencias',
      redirect: (BuildContext context, GoRouterState state) => '/vehiculo/reportar-incidencia',
    );

/// Perfil
GoRoute perfilRoute() => animatedRoute(
      path: '/perfil',
      name: 'perfil',
      builder: (_) => const PerfilPage(),
    );

/// Notificaciones
GoRoute notificacionesRoute() => animatedRoute(
      path: '/notificaciones',
      name: 'notificaciones',
      builder: (_) => const NotificacionesPage(),
    );

/// Vestuario
GoRoute vestuarioRoute() => animatedRoute(
      path: '/vestuario',
      name: 'vestuario',
      builder: (_) => const VestuarioPage(),
    );
