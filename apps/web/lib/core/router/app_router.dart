import 'dart:async';

import 'package:ambutrack_web/app/app.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/layout/main_layout.dart';
import 'package:ambutrack_web/core/router/auth_guard.dart';
import 'package:ambutrack_web/features/administracion/auditoria/presentation/pages/auditorias_logs_page.dart';
import 'package:ambutrack_web/features/administracion/configuracion/presentation/pages/configuracion_general_page.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/pages/multicentro_page.dart';
import 'package:ambutrack_web/features/administracion/permisos/presentation/pages/permisos_acceso_page.dart';
import 'package:ambutrack_web/features/agenda_pendientes/presentation/pages/agenda_pendientes_page.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/presentation/pages/control_farmacia_page.dart';
import 'package:ambutrack_web/features/almacen/presentation/pages/almacen_dashboard_page.dart';
import 'package:ambutrack_web/features/almacen/presentation/pages/checklist_productos_page.dart';
import 'package:ambutrack_web/features/almacen/presentation/pages/movimientos_stock_page.dart';
import 'package:ambutrack_web/features/almacen/presentation/pages/oxigeno_flota_page.dart';
import 'package:ambutrack_web/features/almacen/presentation/pages/productos_page.dart';
import 'package:ambutrack_web/features/almacen/presentation/pages/proveedores_page.dart';
import 'package:ambutrack_web/features/almacen/presentation/pages/solicitudes_reposicion_page.dart';
import 'package:ambutrack_web/features/ausencias/presentation/pages/ausencias_page.dart';
import 'package:ambutrack_web/features/auth/domain/repositories/auth_repository.dart';
import 'package:ambutrack_web/features/auth/presentation/pages/login_page.dart';
import 'package:ambutrack_web/features/auth/presentation/pages/logout_page.dart';
import 'package:ambutrack_web/features/auth/presentation/pages/usa_app_movil_page.dart';
import 'package:ambutrack_web/features/contratos/presentation/pages/contratos_page.dart';
import 'package:ambutrack_web/features/cuadrante/asignaciones/presentation/pages/asignaciones_page.dart';
import 'package:ambutrack_web/features/cuadrante/asignaciones/presentation/pages/cuadrante_mensual_page.dart';
import 'package:ambutrack_web/features/cuadrante/bases/presentation/pages/bases_page.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/pages/cuadrante_page.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_visual/presentation/pages/cuadrante_visual_page.dart';
import 'package:ambutrack_web/features/cuadrante/dotaciones/presentation/pages/dotaciones_page.dart';
import 'package:ambutrack_web/features/cuadrante/excepciones_festivos/presentation/pages/excepciones_festivos_page.dart';
import 'package:ambutrack_web/features/error/pages/forbidden_page.dart';
import 'package:ambutrack_web/features/error/pages/not_found_page.dart';
import 'package:ambutrack_web/features/home/home_page_v2.dart';
import 'package:ambutrack_web/features/incidencias/presentation/pages/incidencias_page.dart';
import 'package:ambutrack_web/features/informes/presentation/pages/costes_informe_page.dart';
import 'package:ambutrack_web/features/informes/presentation/pages/flota_informe_page.dart';
import 'package:ambutrack_web/features/informes/presentation/pages/indicadores_calidad_page.dart';
import 'package:ambutrack_web/features/informes/presentation/pages/personal_informe_page.dart';
import 'package:ambutrack_web/features/informes/presentation/pages/satisfaccion_paciente_page.dart';
import 'package:ambutrack_web/features/informes/presentation/pages/servicios_realizados_page.dart';
import 'package:ambutrack_web/features/itv_revisiones/presentation/pages/itv_revisiones_page.dart';
import 'package:ambutrack_web/features/mantenimiento/presentation/pages/mantenimiento_preventivo_page_v2.dart';
import 'package:ambutrack_web/features/perfil/presentation/pages/perfil_page.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/pages/calendario_laboral_page.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/pages/control_horario_page.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/control_horario_barras.dart';
import 'package:ambutrack_web/features/personal/horarios/presentation/pages/fichajes_page.dart';
import 'package:ambutrack_web/features/personal/horarios/presentation/pages/inicios_turno_page.dart';
import 'package:ambutrack_web/features/personal/personal_page.dart';
import 'package:ambutrack_web/features/personal/presentation/pages/certificaciones_catalogo_page.dart';
import 'package:ambutrack_web/features/personal/presentation/pages/cursos_catalogo_page.dart';
import 'package:ambutrack_web/features/personal/presentation/pages/documentacion_personal_page.dart';
import 'package:ambutrack_web/features/personal/presentation/pages/equipamiento_personal_page.dart';
import 'package:ambutrack_web/features/personal/presentation/pages/evaluaciones_page.dart';
import 'package:ambutrack_web/features/personal/presentation/pages/formacion_page.dart';
import 'package:ambutrack_web/features/personal/presentation/pages/historial_medico_page.dart';
import 'package:ambutrack_web/features/personal/presentation/pages/horarios_page.dart';
import 'package:ambutrack_web/features/personal/presentation/pages/vestuario_page.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/pages/planificacion_ausencias_page.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/pages/estado_servicios_page.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/pages/generar_diarios_page.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/pages/historico_servicios_page.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/pages/programacion_recurrente_page.dart';
import 'package:ambutrack_web/features/servicios/operativa/presentation/pages/servicios_urgentes_page.dart';
import 'package:ambutrack_web/features/servicios/pacientes/presentation/pages/pacientes_page.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/pages/servicios_page.dart';
import 'package:ambutrack_web/features/stock_vestuario/presentation/pages/solicitudes_vestuario_page.dart';
import 'package:ambutrack_web/features/stock_vestuario/presentation/pages/stock_vestuario_page.dart';
import 'package:ambutrack_web/features/tablas/categorias_vehiculo/presentation/pages/categoria_vehiculo_page.dart';
import 'package:ambutrack_web/features/tablas/centros_hospitalarios/presentation/pages/centros_hospitalarios_page.dart';
import 'package:ambutrack_web/features/tablas/especialidades_medicas/presentation/pages/especialidades_medicas_page.dart';
import 'package:ambutrack_web/features/tablas/facultativos/presentation/pages/facultativos_page.dart';
import 'package:ambutrack_web/features/tablas/localidades/presentation/pages/localidades_page.dart';
import 'package:ambutrack_web/features/tablas/motivos_cancelacion/presentation/pages/motivos_cancelacion_page.dart';
import 'package:ambutrack_web/features/tablas/motivos_traslado/presentation/pages/motivos_traslado_page.dart';
import 'package:ambutrack_web/features/tablas/plantillas_equipamiento/presentation/pages/plantillas_equipamiento_page.dart';
import 'package:ambutrack_web/features/tablas/protocolos_normativas/presentation/pages/protocolos_normativas_page.dart';
import 'package:ambutrack_web/features/tablas/provincias/presentation/pages/provincias_page.dart';
import 'package:ambutrack_web/features/tablas/tipos_paciente/presentation/pages/tipos_paciente_page.dart';
import 'package:ambutrack_web/features/tablas/tipos_traslado/presentation/pages/tipos_traslado_page.dart';
import 'package:ambutrack_web/features/tablas/tipos_vehiculo/presentation/pages/tipos_vehiculo_page.dart';
import 'package:ambutrack_web/features/tablas/vehiculos_catalogo/presentation/pages/catalogo_vehiculos_page.dart';
import 'package:ambutrack_web/features/taller/presentation/pages/alertas_mantenimiento_page.dart';
import 'package:ambutrack_web/features/taller/presentation/pages/control_repuestos_page.dart';
import 'package:ambutrack_web/features/taller/presentation/pages/historial_reparaciones_page.dart';
import 'package:ambutrack_web/features/taller/presentation/pages/ordenes_reparacion_page.dart';
import 'package:ambutrack_web/features/taller/presentation/pages/proveedores_taller_page.dart';
import 'package:ambutrack_web/features/taller/presentation/pages/repuestos_taller_page.dart';
import 'package:ambutrack_web/features/taller/presentation/pages/talleres_page.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/pages/incidencias_servicio_page.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/pages/planificar_mapa_ventana_page.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/pages/planificar_servicios_page.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/pages/rutas_tecnicos_page.dart';
import 'package:ambutrack_web/features/turnos/presentation/pages/plantillas_turnos_page.dart';
import 'package:ambutrack_web/features/usuarios/presentation/pages/usuarios_page.dart';
import 'package:ambutrack_web/features/vacaciones/presentation/pages/vacaciones_page.dart';
import 'package:ambutrack_web/features/vehiculos/consumo_km_page.dart';
import 'package:ambutrack_web/features/vehiculos/documentacion/presentation/pages/documentacion_vehiculos_page.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/pages/ficha_vehiculo_page.dart';
import 'package:ambutrack_web/features/vehiculos/geolocalizacion_page.dart';
import 'package:ambutrack_web/features/vehiculos/historial_averias_page.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/pages/its_page.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/pages/stock_equipamiento_page.dart';
import 'package:ambutrack_web/features/vehiculos/vehiculo_stock_page.dart';
import 'package:ambutrack_web/features/vehiculos/vehiculos_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';


/// Transición profesional Fade + Scale para todas las páginas
///
/// Características:
/// - Fade suave con opacidad
/// - Scale sutil (95% → 100%)
/// - Curva easeOutCubic para sensación natural
/// - Duración: 250ms (profesional y rápida)
Page<T> _buildPageWithTransition<T>({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionsBuilder: (BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: 0.95,
            end: 1.0,
          ).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
          ),
          child: child,
        ),
      );
    },
    transitionDuration: const Duration(milliseconds: 250),
  );
}

/// Configuración del enrutamiento de la aplicación
///
/// Define todas las rutas disponibles en la aplicación.
/// Utiliza GoRouter con ShellRoute para mantener el MainLayout fijo
/// mientras el contenido cambia dinámicamente según la ruta.
/// Incluye protección de autenticación mediante AuthGuard.
/// Todas las páginas usan transición profesional Fade + Scale.
final GoRouter appRouter = GoRouter(
  navigatorKey: appNavigatorKey,
  redirect: AuthGuard.redirect,
  refreshListenable: GoRouterRefreshStream(getIt<AuthRepository>().authStateChanges),
  errorBuilder: (BuildContext context, GoRouterState state) => const NotFoundPage(),
  routes: <RouteBase>[
    // Ruta de Login (sin MainLayout)
    GoRoute(
      path: '/login',
      name: 'login',
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const LoginPage(),
      ),
    ),

    // Ruta de Error 403 - Acceso Denegado (sin MainLayout)
    GoRoute(
      path: '/403',
      name: 'forbidden',
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const ForbiddenPage(),
      ),
    ),

    // Conductor / sanitario: su trabajo está en la app móvil (sin MainLayout)
    GoRoute(
      path: AuthGuard.rutaUsaAppMovil,
      name: 'usa_app_movil',
      pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const UsaAppMovilPage(),
      ),
    ),

    // Mapa de planificación en otra ventana (sin MainLayout); mismo permiso que Planificar
    GoRoute(
      path: '/servicios/planificar/mapa',
      name: 'servicios_planificar_mapa',
      pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const PlanificarMapaVentanaPage(),
      ),
    ),

    // Rutas protegidas con MainLayout
    ShellRoute(
      builder: (BuildContext context, GoRouterState state, Widget child) {
        return MainLayout(location: state.uri.path, child: child);
      },
      routes: <RouteBase>[
        // Home / Dashboard
        GoRoute(
          path: '/',
          name: 'home',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const HomePageV2(),
      ),
        ),
        GoRoute(
          path: '/dashboard',
          name: 'dashboard',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const HomePageV2(),
      ),
        ),

        // ==================== TABLAS ====================
        // Centros Hospitalarios
        GoRoute(
          path: '/tablas/centros-hospitalarios',
          name: 'tablas_centros_hospitalarios',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const CentrosHospitalariosPage(),
      ),
        ),
        // Motivos de Traslado
        GoRoute(
          path: '/tablas/motivos-traslado',
          name: 'tablas_motivos_traslado',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const MotivosTrasladoPage(),
      ),
        ),
        // Tipos de Traslado
        GoRoute(
          path: '/tablas/tipos-traslado',
          name: 'tablas_tipos_traslado',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const TiposTrasladoPage(),
      ),
        ),
        // Motivos de Cancelación
        GoRoute(
          path: '/tablas/motivos-cancelacion',
          name: 'tablas_motivos_cancelacion',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const MotivosCancelacionPage(),
      ),
        ),
        // Tipos de Paciente
        GoRoute(
          path: '/tablas/tipos-paciente',
          name: 'tablas_tipos_paciente',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const TiposPacientePage(),
      ),
        ),
        // Provincias
        GoRoute(
          path: '/tablas/provincias',
          name: 'tablas_provincias',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const ProvinciasPage(),
      ),
        ),
        // Localidades
        GoRoute(
          path: '/tablas/localidades',
          name: 'tablas_localidades',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const LocalidadesPage(),
      ),
        ),
        // Tipos de Vehículo
        GoRoute(
          path: '/tablas/tipos-vehiculo',
          name: 'tablas_tipos_vehiculo',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const TiposVehiculoPage(),
      ),
        ),
        // Plantillas de equipamiento (dotación por tipo de vehículo)
        GoRoute(
          path: '/tablas/plantillas-equipamiento',
          name: 'tablas_plantillas_equipamiento',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const PlantillasEquipamientoPage(),
      ),
        ),
        // Vehículos
        GoRoute(
          path: '/tablas/vehiculos',
          name: 'tablas_vehiculos',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const CatalogoVehiculosPage(),
      ),
        ),
        // Facultativos
        GoRoute(
          path: '/tablas/facultativos',
          name: 'tablas_facultativos',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const FacultativosPage(),
      ),
        ),
        // Protocolos y Normativas
        GoRoute(
          path: '/tablas/protocolos',
          name: 'tablas_protocolos',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const ProtocolosNormativasPage(),
      ),
        ),
        // Categorías de Vehículos
        GoRoute(
          path: '/tablas/categorias-vehiculos',
          name: 'tablas_categorias_vehiculos',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const CategoriasVehiculoPage(),
      ),
        ),
        // Especialidades Médicas
        GoRoute(
          path: '/tablas/especialidades',
          name: 'tablas_especialidades',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const EspecialidadesMedicasPage(),
      ),
        ),

        // ==================== SERVICIOS ====================
        // Pacientes
        GoRoute(
          path: '/servicios/pacientes',
          name: 'servicios_pacientes',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
            key: state.pageKey,
            child: const PacientesPage(),
          ),
        ),
        // Servicios
        GoRoute(
          path: '/servicios/servicios',
          name: 'servicios_servicios',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
            key: state.pageKey,
            child: const ServiciosPage(),
          ),
        ),
        // Generar Servicios Diarios
        GoRoute(
          path: '/servicios/generar-diarios',
          name: 'servicios_generar_diarios',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const GenerarDiariosPage(),
      ),
        ),
        // Planificar Servicios
        GoRoute(
          path: '/servicios/planificar',
          name: 'servicios_planificar',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const PlanificarServiciosPage(),
      ),
        ),
        // Incidencias de servicio reportadas por los conductores
        GoRoute(
          path: '/servicios/planificar/incidencias',
          name: 'servicios_incidencias',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const IncidenciasServicioPage(),
      ),
        ),
        // Rutas de Técnicos
        GoRoute(
          path: '/servicios/rutas',
          name: 'servicios_rutas',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const RutasTecnicosPage(),
      ),
        ),
        // Servicios Urgentes
        GoRoute(
          path: '/servicios/urgentes',
          name: 'servicios_urgentes',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const ServiciosUrgentesPage(),
      ),
        ),
        // Programación Recurrente
        GoRoute(
          path: '/servicios/programacion-recurrente',
          name: 'servicios_programacion_recurrente',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const ProgramacionRecurrentePage(),
      ),
        ),
        // Histórico de Servicios
        GoRoute(
          path: '/servicios/historico',
          name: 'servicios_historico',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const HistoricoServiciosPage(),
      ),
        ),
        // Estado del Servicio
        GoRoute(
          path: '/servicios/estado',
          name: 'servicios_estado',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const EstadoServiciosPage(),
      ),
        ),
        // Agenda de Pendientes
        GoRoute(
          path: '/servicios/agenda-pendientes',
          name: 'servicios_agenda_pendientes',
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildPageWithTransition(
            key: state.pageKey,
            child: const AgendaPendientesPage(),
          ),
        ),

        // ==================== PERSONAL ====================
        // Personal
        GoRoute(
          path: '/personal',
          name: 'personal',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const PersonalPage(),
      ),
        ),
        // Formación y Certificaciones
        GoRoute(
          path: '/personal/formacion',
          name: 'personal_formacion',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const FormacionPage(),
      ),
        ),
        // Catálogo de Certificaciones
        GoRoute(
          path: '/personal/formacion/certificaciones',
          name: 'personal_formacion_certificaciones',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const CertificacionesCatalogoPage(),
      ),
        ),
        // Catálogo de Cursos
        GoRoute(
          path: '/personal/formacion/cursos',
          name: 'personal_formacion_cursos',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const CursosCatalogoPage(),
      ),
        ),
        // Documentación
        GoRoute(
          path: '/personal/documentacion',
          name: 'personal_documentacion',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const DocumentacionPersonalPage(),
      ),
        ),
        // ==================== CUADRANTE ====================
        // Bases/Centros
        GoRoute(
          path: '/cuadrante/bases',
          name: 'cuadrante_bases',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const BasesPage(),
      ),
        ),
        // Dotaciones
        GoRoute(
          path: '/cuadrante/dotaciones',
          name: 'cuadrante_dotaciones',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const DotacionesPage(),
      ),
        ),
        // Asignaciones
        GoRoute(
          path: '/cuadrante/asignaciones',
          name: 'cuadrante_asignaciones',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const AsignacionesPage(),
      ),
        ),
        // Horarios y Turnos (movido a Cuadrante)
        GoRoute(
          path: '/cuadrante/horarios',
          name: 'cuadrante_horarios',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const HorariosPage(),
      ),
        ),
        // Fichajes con ubicaciones GPS
        GoRoute(
          path: '/personal/fichajes',
          name: 'personal_fichajes',
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildPageWithTransition(
            key: state.pageKey,
            child: const FichajesPage(),
          ),
        ),
        // Control horario completo (jornadas, incidencias, correcciones e informes)
        GoRoute(
          path: '/personal/control-horario',
          name: 'personal_control_horario',
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildPageWithTransition(
            key: state.pageKey,
            child: const ControlHorarioPage(),
          ),
        ),
        // Calendario laboral por trabajador (mes/año, horas fichadas, PDF)
        GoRoute(
          path: '/personal/calendario-laboral',
          name: 'personal_calendario_laboral',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
            key: state.pageKey,
            child: CalendarioLaboralPage(personaId: state.uri.queryParameters['persona']),
          ),
        ),
        // Inicios de turno (validación por coordinación de inicios fuera de base)
        GoRoute(
          path: '/personal/inicios-turno',
          name: 'personal_inicios_turno',
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildPageWithTransition(
            key: state.pageKey,
            child: const IniciosTurnoPage(),
          ),
        ),
        // Excepciones y Festivos
        GoRoute(
          path: '/cuadrante/excepciones',
          name: 'cuadrante_excepciones',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const ExcepcionesFestivosPage(),
      ),
      ),
        // Cuadrante Visual (Drag & Drop)
        GoRoute(
          path: '/cuadrante/visual',
          name: 'cuadrante_visual',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const CuadranteVisualPage(),
      ),
        ),
        // Cuadrante Mensual Unificado
        GoRoute(
          path: '/cuadrante/mensual',
          name: 'cuadrante_mensual',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const CuadranteMensualPage(),
      ),
        ),

        // ==================== PERSONAL ====================
        // Ausencias
        GoRoute(
          path: '/personal/ausencias',
          name: 'personal_ausencias',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const AusenciasPage(),
      ),
        ),
        // Planificación de vacaciones y ausencias (Gantt + pendientes)
        GoRoute(
          path: '/personal/ausencias/planificacion',
          name: 'personal_planificacion_ausencias',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
            key: state.pageKey,
            child: const PlanificacionAusenciasPage(),
          ),
        ),
        // Vacaciones
        GoRoute(
          path: '/personal/vacaciones',
          name: 'personal_vacaciones',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const VacacionesPage(),
      ),
        ),
        // Evaluaciones de Desempeño
        GoRoute(
          path: '/personal/evaluaciones',
          name: 'personal_evaluaciones',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const EvaluacionesPage(),
      ),
        ),
        // Historial Médico
        GoRoute(
          path: '/personal/historial-medico',
          name: 'personal_historial_medico',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const HistorialMedicoPage(),
      ),
        ),
        // Equipamiento del Personal
        GoRoute(
          path: '/personal/equipamiento',
          name: 'personal_equipamiento',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const EquipamientoPersonalPage(),
      ),
        ),
        // Vestuario
        GoRoute(
          path: '/personal/vestuario',
          name: 'personal_vestuario',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const VestuarioPage(),
      ),
        ),
        // Stock de Vestuario
        GoRoute(
          path: '/personal/stock-vestuario',
          name: 'personal_stock_vestuario',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const StockVestuarioPage(),
      ),
        ),
        // Solicitudes de Vestuario
        GoRoute(
          path: '/personal/solicitudes-vestuario',
          name: 'personal_solicitudes_vestuario',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const SolicitudesVestuarioPage(),
      ),
        ),
        // Cuadrante de Personal
        GoRoute(
          path: '/personal/cuadrante',
          name: 'personal_cuadrante',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const CuadrantePage(),
      ),
        ),
        // Plantillas de Turnos
        GoRoute(
          path: '/personal/plantillas-turnos',
          name: 'plantillas_turnos',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const PlantillasTurnosPage(),
      ),
        ),

        // ==================== VEHÍCULOS ====================
        // Vehículos
        GoRoute(
          path: '/vehiculos',
          name: 'vehiculos',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const VehiculosPage(),
      ),
        ),
        // Mantenimiento Preventivo
        GoRoute(
          path: '/flota/mantenimiento-preventivo',
          name: 'flota_mantenimiento_preventivo',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const MantenimientoPreventivoPageV2(),
      ),
        ),
        // ITV y Revisiones
        GoRoute(
          path: '/flota/itv-revisiones',
          name: 'flota_itv',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const ItvRevisionesPage(),
      ),
        ),
        // ITS (Inspección Técnico-Sanitaria)
        GoRoute(
          path: '/flota/its',
          name: 'flota_its',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const ItsPage(),
      ),
        ),
        // Documentación
        GoRoute(
          path: '/flota/documentacion',
          name: 'flota_documentacion',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const DocumentacionVehiculosPage(),
      ),
        ),
        // Geolocalización
        GoRoute(
          path: '/flota/geolocalizacion',
          name: 'flota_geolocalizacion',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const GeolocalizacionPage(),
      ),
        ),
        // Consumo y Km
        GoRoute(
          path: '/flota/consumo-km',
          name: 'flota_consumo',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const ConsumoKmPage(),
      ),
        ),
        // Historial de Averías
        GoRoute(
          path: '/flota/historial-averias',
          name: 'flota_historial_averias',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const HistorialAveriasPage(),
      ),
        ),
        // Stock de Equipamiento de Vehículos
        GoRoute(
          path: '/flota/stock-equipamiento',
          name: 'flota_stock_equipamiento',
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildPageWithTransition(
            key: state.pageKey,
            child: const StockEquipamientoPage(),
          ),
        ),

        // Ficha completa de un vehículo
        GoRoute(
          path: '/flota/vehiculo/:vehiculoId',
          name: 'flota_ficha_vehiculo',
          pageBuilder: (BuildContext context, GoRouterState state) {
            final String vehiculoId = state.pathParameters['vehiculoId']!;
            return _buildPageWithTransition(
              key: state.pageKey,
              child: FichaVehiculoPage(vehiculoId: vehiculoId),
            );
          },
        ),

        // Stock de vehículo individual
        GoRoute(
          path: '/flota/vehiculo/:vehiculoId/stock',
          name: 'flota_stock_vehiculo',
          pageBuilder: (BuildContext context, GoRouterState state) {
            final String vehiculoId = state.pathParameters['vehiculoId']!;
            return _buildPageWithTransition(
              key: state.pageKey,
              child: VehiculoStockPage(vehiculoId: vehiculoId),
            );
          },
        ),

        // ==================== INFORMES ====================
        // Servicios Realizados
        GoRoute(
          path: '/informes/servicios-realizados',
          name: 'informes_servicios_realizados',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const ServiciosRealizadosPage(),
      ),
        ),
        // Indicadores de Calidad
        GoRoute(
          path: '/informes/indicadores-calidad',
          name: 'informes_indicadores_calidad',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const IndicadoresCalidadPage(),
      ),
        ),
        // Informe de control horario (abre el resumen mensual)
        GoRoute(
          path: '/informes/control-horario',
          name: 'informes_control_horario',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const ControlHorarioPage(tabInicial: ControlHorarioTab.resumen),
      ),
        ),
        // Informes de Personal
        GoRoute(
          path: '/informes/personal',
          name: 'informes_personal',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const PersonalInformePage(),
      ),
        ),
        // Estadísticas de Flota
        GoRoute(
          path: '/informes/estadisticas-flota',
          name: 'informes_estadisticas_flota',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const FlotaInformePage(),
      ),
        ),
        // Satisfacción del Paciente
        GoRoute(
          path: '/informes/satisfaccion-paciente',
          name: 'informes_satisfaccion',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const SatisfaccionPacientePage(),
      ),
        ),
        // Costes Operativos
        GoRoute(
          path: '/informes/costes-operativos',
          name: 'informes_costes',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const CostesInformePage(),
      ),
        ),

        // ==================== TALLER ====================
        // Órdenes de Reparación
        GoRoute(
          path: '/taller/ordenes-reparacion',
          name: 'taller_ordenes_reparacion',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const OrdenesReparacionPage(),
      ),
        ),
        // Historial de Reparaciones
        GoRoute(
          path: '/taller/historial-reparaciones',
          name: 'taller_historial_reparaciones',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const HistorialReparacionesPage(),
      ),
        ),
        // Control de Repuestos
        GoRoute(
          path: '/taller/control-repuestos',
          name: 'taller_control_repuestos',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const ControlRepuestosPage(),
      ),
        ),
        // Catálogo y stock de repuestos del taller
        GoRoute(
          path: '/taller/repuestos',
          name: 'taller_repuestos',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const RepuestosTallerPage(),
      ),
        ),
        // Alertas de Mantenimiento Preventivo
        GoRoute(
          path: '/taller/alertas-mantenimiento',
          name: 'taller_alertas_mantenimiento',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const AlertasMantenimientoPage(),
      ),
        ),
        // Catálogo de Talleres
        GoRoute(
          path: '/taller/talleres',
          name: 'taller_talleres',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const TalleresPage(),
      ),
        ),
        // Gestión de Proveedores
        GoRoute(
          path: '/taller/proveedores',
          name: 'taller_proveedores',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const ProveedoresTallerPage(),
      ),
        ),

        // ==================== ADMINISTRACIÓN ====================
        // Contratos
        GoRoute(
          path: '/administracion/contratos',
          name: 'administracion_contratos',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const ContratosPage(),
      ),
        ),
        // Incidencias
        GoRoute(
          path: '/administracion/incidencias',
          name: 'administracion_incidencias',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const IncidenciasPage(),
      ),
        ),
        // Usuarios y Roles
        GoRoute(
          path: '/administracion/usuarios-roles',
          name: 'administracion_usuarios',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const UsuariosPage(),
      ),
        ),
        // Permisos de Acceso
        GoRoute(
          path: '/administracion/permisos-acceso',
          name: 'administracion_permisos',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const PermisosAccesoPage(),
      ),
        ),
        // Auditorías y Logs
        GoRoute(
          path: '/administracion/auditorias-logs',
          name: 'administracion_auditorias',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const AuditoriasLogsPage(),
      ),
        ),
        // Multi-centro / Multi-empresa
        GoRoute(
          path: '/administracion/multicentro',
          name: 'administracion_multicentro',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const MulticentroPage(),
      ),
        ),
        // Configuración General
        GoRoute(
          path: '/administracion/configuracion-general',
          name: 'administracion_configuracion',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const ConfiguracionGeneralPage(),
      ),
        ),

        // ==================== CONFIGURACIÓN Y USUARIO ====================
        GoRoute(
          path: '/configuracion',
          name: 'configuracion',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const ConfiguracionGeneralPage(title: 'Configuración'),
      ),
        ),
        GoRoute(
          path: '/perfil',
          name: 'perfil',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const PerfilPage(),
      ),
        ),

        // ==================== ALMACÉN GENERAL ====================
        // Dashboard de Almacén
        GoRoute(
          path: '/almacen/dashboard',
          name: 'almacen_dashboard',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const AlmacenDashboardPage(),
      ),
        ),
        // Gestión de Proveedores
        GoRoute(
          path: '/almacen/proveedores',
          name: 'almacen_proveedores',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const ProveedoresPage(),
      ),
        ),
        // Gestión de Productos (Catálogo)
        GoRoute(
          path: '/almacen/productos',
          name: 'almacen_productos',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const ProductosPage(),
      ),
        ),
        // Movimientos de Stock (Historial)
        GoRoute(
          path: '/almacen/movimientos',
          name: 'almacen_movimientos',
          pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildPageWithTransition(
        key: state.pageKey,
        child: const MovimientosStockPage(),
      ),
        ),
        // Solicitudes de reposición de material de los vehículos
        GoRoute(
          path: '/almacen/solicitudes',
          name: 'almacen_solicitudes',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
            key: state.pageKey,
            child: const SolicitudesReposicionPage(),
          ),
        ),
        // Niveles de oxígeno de toda la flota
        GoRoute(
          path: '/almacen/oxigeno',
          name: 'almacen_oxigeno',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
            key: state.pageKey,
            child: const OxigenoFlotaPage(),
          ),
        ),
        // Control de caducidades de farmacia (revisión mensual del almacén sanitario)
        GoRoute(
          path: '/almacen/control-farmacia',
          name: 'almacen_control_farmacia',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
            key: state.pageKey,
            child: const ControlFarmaciaPage(),
          ),
        ),
        // Enlace checklist ↔ productos (un ítem ausente pide reposición)
        GoRoute(
          path: '/almacen/checklist-productos',
          name: 'almacen_checklist_productos',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
            key: state.pageKey,
            child: const ChecklistProductosPage(),
          ),
        ),

        GoRoute(
          path: '/logout',
          name: 'logout',
          pageBuilder: (BuildContext context, GoRouterState state) => _buildPageWithTransition(
        key: state.pageKey,
        child: const LogoutPage(),
      ),
        ),
      ],
    ),
  ],
);

/// Extensión para facilitar la navegación
extension NavigationExtension on GoRouter {
  /// Navega a la página de inicio
  void goToHome() => go('/');

  // Agrega más métodos de navegación según necesites
  // void goToProfile() => go('/profile');
}

/// Clase para convertir un Stream en un Listenable para GoRouter
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<Object?> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
          (_) => notifyListeners(),
        );
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
